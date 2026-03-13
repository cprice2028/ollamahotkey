import Foundation
import SwiftUI
import Combine
import UniformTypeIdentifiers

struct AttachedFile: Identifiable {
    let id = UUID()
    let name: String
    let content: String
    let isImage: Bool
    let imageData: Data?

    init(name: String, content: String) {
        self.name = name
        self.content = content
        self.isImage = false
        self.imageData = nil
    }

    init(name: String, imageData: Data) {
        self.name = name
        self.content = ""
        self.isImage = true
        self.imageData = imageData
    }
}

class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var inputText: String = ""
    @Published var isStreaming: Bool = false
    @Published var attachedFiles: [AttachedFile] = []

    private var streamingMessageId: UUID?

    func sendMessage(service: OllamaService) {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (!text.isEmpty || !attachedFiles.isEmpty), !isStreaming else { return }

        // Build message content including file contents
        var fullContent = text
        for file in attachedFiles where !file.isImage {
            fullContent += "\n\n[File: \(file.name)]\n\(file.content)"
        }

        inputText = ""
        attachedFiles = []

        let userMessage = ChatMessage(role: "user", content: fullContent)
        messages.append(userMessage)

        let assistantMessage = ChatMessage(role: "assistant", content: "")
        streamingMessageId = assistantMessage.id
        messages.append(assistantMessage)
        isStreaming = true

        service.onToken = { [weak self] token in
            guard let self = self, let id = self.streamingMessageId else { return }
            if let idx = self.messages.firstIndex(where: { $0.id == id }) {
                self.messages[idx].content += token
            }
        }

        service.onComplete = { [weak self] in
            self?.isStreaming = false
            self?.streamingMessageId = nil
        }

        service.onError = { [weak self] error in
            guard let self = self, let id = self.streamingMessageId else { return }
            if let idx = self.messages.firstIndex(where: { $0.id == id }) {
                self.messages[idx].content = "Error: \(error)"
            }
            self.isStreaming = false
        }

        service.sendMessage(messages: messages.dropLast().map { $0 })
    }

    func clearHistory() {
        messages = []
    }

    func stopStreaming(service: OllamaService) {
        service.cancelStream()
        isStreaming = false
    }

    func attachFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false

        var types: [UTType] = [.plainText, .pdf, .png, .jpeg, .gif]
        let exts = ["swift", "py", "js", "ts", "json", "md", "csv", "html", "css", "txt"]
        for ext in exts {
            if let t = UTType(filenameExtension: ext) { types.append(t) }
        }
        panel.allowedContentTypes = types

        panel.begin { [weak self] response in
            guard response == .OK else { return }
            for url in panel.urls {
                self?.processFile(url: url)
            }
        }
    }

    private func processFile(url: URL) {
        let name = url.lastPathComponent
        let imageExtensions = ["png", "jpg", "jpeg", "gif", "webp"]

        if imageExtensions.contains(url.pathExtension.lowercased()) {
            if let data = try? Data(contentsOf: url) {
                DispatchQueue.main.async {
                    self.attachedFiles.append(AttachedFile(name: name, imageData: data))
                }
            }
        } else {
            if let content = try? String(contentsOf: url, encoding: .utf8) {
                DispatchQueue.main.async {
                    self.attachedFiles.append(AttachedFile(name: name, content: content))
                }
            }
        }
    }
}
