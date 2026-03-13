import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var service: OllamaService
    @Environment(\.dismiss) var dismiss
    @State private var urlInput: String = ""
    @State private var isTesting = false
    @State private var testResult: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Settings")
                .font(.system(size: 16, weight: .semibold))

            // Server URL
            VStack(alignment: .leading, spacing: 6) {
                Text("Ollama Server URL")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)

                HStack {
                    TextField("http://192.168.4.69:11434", text: $urlInput)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 13, design: .monospaced))

                    Button(isTesting ? "Testing..." : "Test") {
                        testConnection()
                    }
                    .disabled(isTesting)
                }

                if let result = testResult {
                    Text(result)
                        .font(.system(size: 11))
                        .foregroundStyle(result.contains("✓") ? .green : .red)
                }
            }

            // Model
            VStack(alignment: .leading, spacing: 6) {
                Text("Default Model")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)

                if service.availableModels.isEmpty {
                    Text("Connect to server to see models")
                        .font(.system(size: 12))
                        .foregroundStyle(.tertiary)
                } else {
                    Picker("", selection: $service.selectedModel) {
                        ForEach(service.availableModels, id: \.self) { model in
                            Text(model).tag(model)
                        }
                    }
                    .labelsHidden()
                }
            }

            // Hotkey info
            VStack(alignment: .leading, spacing: 6) {
                Text("Hotkey")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                HStack {
                    KeyCapView(key: "⌥")
                    Text("+")
                        .foregroundStyle(.secondary)
                    KeyCapView(key: "Space")
                }
            }

            Spacer()

            // Save
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                Button("Save") {
                    service.serverURL = urlInput
                    service.saveSettings()
                    Task { await service.fetchModels() }
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 380, height: 300)
        .onAppear {
            urlInput = service.serverURL
        }
    }

    private func testConnection() {
        isTesting = true
        testResult = nil
        service.serverURL = urlInput

        Task {
            await service.fetchModels()
            DispatchQueue.main.async {
                isTesting = false
                if service.isConnected {
                    testResult = "✓ Connected — \(service.availableModels.count) models found"
                } else {
                    testResult = "✗ Could not connect to server"
                }
            }
        }
    }
}

struct KeyCapView: View {
    let key: String
    var body: some View {
        Text(key)
            .font(.system(size: 12, weight: .medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(Color.primary.opacity(0.2), lineWidth: 1)
                    )
            )
    }
}
