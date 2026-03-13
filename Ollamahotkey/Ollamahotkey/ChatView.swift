import SwiftUI

struct ChatView: View {
    @EnvironmentObject var viewModel: ChatViewModel
    @EnvironmentObject var service: OllamaService
    @FocusState private var inputFocused: Bool
    @State private var showSettings = false

    var body: some View {
        ZStack {
            // Background
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(
                            Color(nsColor: .windowBackgroundColor).opacity(0.85)
                        )
                )

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 10)

                Divider().opacity(0.3)

                // Messages
                if viewModel.messages.isEmpty {
                    emptyStateView
                } else {
                    messagesView
                }

                Divider().opacity(0.3)

                // Input
                inputView
                    .padding(12)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .onAppear {
            inputFocused = true
            Task { await service.fetchModels() }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(service)
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack(spacing: 10) {
            // Status dot
            Circle()
                .fill(service.isConnected ? Color.green : Color.red)
                .frame(width: 7, height: 7)
                .shadow(color: service.isConnected ? .green : .red, radius: 3)

            // Model picker
            if service.availableModels.isEmpty {
                Text(service.isConnected ? "Loading..." : "Not connected")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
            } else {
                Menu {
                    ForEach(service.availableModels, id: \.self) { model in
                        Button(model) {
                            service.selectedModel = model
                            service.saveSettings()
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(service.selectedModel)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.primary)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }

            Spacer()

            // Clear button
            if !viewModel.messages.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.clearHistory()
                    }
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Clear conversation")
            }

            // Settings
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Settings")

            // Shortcut hint
            Text("⌥Space to hide")
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 32))
                .foregroundStyle(.tertiary)
            Text("Ask me anything")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
            Text("Running \(service.selectedModel) locally")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
            Spacer()
        }
    }

    // MARK: - Messages

    private var messagesView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(viewModel.messages) { message in
                        MessageRow(message: message)
                            .id(message.id)
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 12) 
            }
            .onChange(of: viewModel.messages.last?.content) {
                if let last = viewModel.messages.last {
                    withAnimation {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    // MARK: - Input

    private var inputView: some View {
        VStack(spacing: 8) {
            // Attached files chips
            if !viewModel.attachedFiles.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(viewModel.attachedFiles) { file in
                            HStack(spacing: 4) {
                                Image(
                                    systemName: file.isImage
                                        ? "photo" : "doc.text"
                                )
                                .font(.system(size: 10))
                                Text(file.name)
                                    .font(.system(size: 11))
                                    .lineLimit(1)
                                Button {
                                    viewModel.attachedFiles.removeAll {
                                        $0.id == file.id
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 9, weight: .bold))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.accentColor.opacity(0.15))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(
                                                Color.accentColor.opacity(0.3),
                                                lineWidth: 1
                                            )
                                    )
                            )
                            .foregroundStyle(Color.accentColor)
                        }
                    }
                }
            }

            HStack(spacing: 8) {
                // Attach button
                Button {
                    viewModel.attachFile()
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(nsColor: .controlBackgroundColor))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(
                                        Color.primary.opacity(0.08),
                                        lineWidth: 1
                                    )
                            )
                            .frame(width: 32, height: 32)
                        Image(systemName: "paperclip")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .help("Attach file")

                TextField(
                    "Message...",
                    text: $viewModel.inputText,
                    axis: .vertical
                )
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .lineLimit(1...5)
                .focused($inputFocused)
                .onSubmit {
                    if !NSEvent.modifierFlags.contains(.shift) {
                        viewModel.sendMessage(service: service)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(nsColor: .controlBackgroundColor))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(
                                    Color.primary.opacity(0.08),
                                    lineWidth: 1
                                )
                        )
                )

                // Send / Stop button
                Button {
                    if viewModel.isStreaming {
                        viewModel.stopStreaming(service: service)
                    } else {
                        viewModel.sendMessage(service: service)
                    }
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(
                                viewModel.isStreaming
                                    ? Color.red.opacity(0.8) : Color.accentColor
                            )
                            .frame(width: 32, height: 32)
                        Image(
                            systemName: viewModel.isStreaming
                                ? "stop.fill" : "arrow.up"
                        )
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                    }
                }
                .buttonStyle(.plain)
                .disabled(
                    viewModel.inputText.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty
                        && viewModel.attachedFiles.isEmpty
                        && !viewModel.isStreaming
                )
                .keyboardShortcut(.return, modifiers: [.command])
            }
        }
    }
}

struct MessageRow: View {
    let message: ChatMessage
    @State private var isCopied = false

    var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if isUser { Spacer(minLength: 40) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                // Role label
                Text(isUser ? "You" : "AI")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 4)

                // Bubble
                VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                    if message.content.isEmpty && isUser == false {
                        TypingIndicator()
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                    }

                    if !message.content.isEmpty {
                        Text(message.content)
                            .font(.system(size: 13))
                            .foregroundStyle(.primary)
                            .textSelection(.enabled)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(
                                        isUser
                                            ? Color.accentColor.opacity(0.15)
                                            : Color(
                                                nsColor: .controlBackgroundColor
                                            )
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(
                                                Color.primary.opacity(0.06),
                                                lineWidth: 1
                                            )
                                    )
                            )
                            .contextMenu {
                                Button("Copy") {
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(
                                        message.content,
                                        forType: .string
                                    )
                                }
                            }
                    }
                }
            }

            if !isUser { Spacer(minLength: 40) }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    @State private var phase = 0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { i in
                Circle()
                    .fill(Color.secondary.opacity(0.5))
                    .frame(width: 6, height: 6)
                    .scaleEffect(phase == i ? 1.3 : 0.8)
                    .animation(
                        .easeInOut(duration: 0.4).repeatForever().delay(
                            Double(i) * 0.15
                        ),
                        value: phase
                    )
            }
        }
        .onAppear {
            phase = 1
        }
    }
}
