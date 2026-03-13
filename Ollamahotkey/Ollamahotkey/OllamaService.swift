import Foundation
import Combine

// MARK: - Models

struct ChatMessage: Identifiable, Codable, Equatable {
    var id = UUID()
    let role: String
    var content: String

    enum CodingKeys: String, CodingKey {
        case role, content
    }
}

struct OllamaChatRequest: Codable {
    let model: String
    let messages: [ChatMessage]
    let stream: Bool
}

struct OllamaChatResponse: Codable {
    let message: ChatMessage?
    let done: Bool
}

struct OllamaModel: Identifiable, Codable {
    var id: String { name }
    let name: String
}

struct OllamaModelsResponse: Codable {
    let models: [OllamaModel]
}

// MARK: - Service

class OllamaService: NSObject, ObservableObject {
    static let shared = OllamaService()

    @Published var availableModels: [String] = []
    @Published var selectedModel: String = "llama3.1:8b"
    @Published var serverURL: String = "http://192.168.4.69:11434"
    @Published var isConnected: Bool = false

    private var streamTask: URLSessionDataTask?
    private var session: URLSession!
    var onToken: ((String) -> Void)?
    var onComplete: (() -> Void)?
    var onError: ((String) -> Void)?

    override init() {
        super.init()
        session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        // Load saved settings
        if let saved = UserDefaults.standard.string(forKey: "serverURL") {
            serverURL = saved
        }
        if let saved = UserDefaults.standard.string(forKey: "selectedModel") {
            selectedModel = saved
        }
        Task { await fetchModels() }
    }

    func saveSettings() {
        UserDefaults.standard.set(serverURL, forKey: "serverURL")
        UserDefaults.standard.set(selectedModel, forKey: "selectedModel")
    }

    @MainActor
    func fetchModels() async {
        guard let url = URL(string: "\(serverURL)/api/tags") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(OllamaModelsResponse.self, from: data)
            availableModels = response.models.map { $0.name }
            isConnected = true
            if !availableModels.contains(selectedModel), let first = availableModels.first {
                selectedModel = first
            }
        } catch {
            isConnected = false
        }
    }

    func sendMessage(messages: [ChatMessage]) {
        guard let url = URL(string: "\(serverURL)/api/chat") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = OllamaChatRequest(model: selectedModel, messages: messages, stream: true)
        request.httpBody = try? JSONEncoder().encode(body)

        streamTask?.cancel()
        streamTask = session.dataTask(with: request)
        streamTask?.resume()
    }

    func cancelStream() {
        streamTask?.cancel()
    }
}

// MARK: - URLSessionDataDelegate for streaming

extension OllamaService: URLSessionDataDelegate {
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard let text = String(data: data, encoding: .utf8) else { return }
        let lines = text.components(separatedBy: "\n")

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }

            if let jsonData = trimmed.data(using: .utf8),
               let response = try? JSONDecoder().decode(OllamaChatResponse.self, from: jsonData) {
                if let token = response.message?.content, !token.isEmpty {
                    DispatchQueue.main.async { self.onToken?(token) }
                }
                if response.done {
                    DispatchQueue.main.async { self.onComplete?() }
                }
            }
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error, (error as NSError).code != NSURLErrorCancelled {
            DispatchQueue.main.async {
                self.onError?(error.localizedDescription)
                self.onComplete?()
            }
        }
    }
}
