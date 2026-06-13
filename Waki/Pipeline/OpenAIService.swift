import Foundation

/// OpenAI-backed implementations of the pipeline protocols.
/// - STT: `POST /v1/audio/transcriptions` (Whisper)
/// - Synthesis: `POST /v1/chat/completions` (gpt-4o-mini) returning JSON
///
/// One type conforms to both protocols since they share auth + the base URL.
struct OpenAIService: TranscriptionService, SummarizationService {
    let apiKey: String
    let sttModel: String
    let llmModel: String
    var baseURL = URL(string: "https://api.openai.com/v1")!
    var session: URLSession = .shared

    // MARK: TranscriptionService

    func transcribe(audioURL url: URL) async throws -> String {
        let endpoint = baseURL.appendingPathComponent("audio/transcriptions")
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let boundary = "waki-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = try multipartBody(boundary: boundary, fileURL: url)

        let (data, response) = try await session.data(for: request)
        try Self.validate(response, data: data, makeError: PipelineError.transcriptionFailed)

        let decoded = try JSONDecoder().decode(TranscriptionResponse.self, from: data)
        return decoded.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func multipartBody(boundary: String, fileURL: URL) throws -> Data {
        var body = Data()
        let fileData = try Data(contentsOf: fileURL)
        let filename = fileURL.lastPathComponent
        let mime = fileURL.pathExtension.lowercased() == "mp4" ? "video/mp4" : "audio/m4a"

        func appendField(_ name: String, _ value: String) {
            body.append("--\(boundary)\r\n")
            body.append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n")
            body.append("\(value)\r\n")
        }

        appendField("model", sttModel)
        appendField("response_format", "json")

        body.append("--\(boundary)\r\n")
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\n")
        body.append("Content-Type: \(mime)\r\n\r\n")
        body.append(fileData)
        body.append("\r\n")
        body.append("--\(boundary)--\r\n")
        return body
    }

    // MARK: SummarizationService

    func synthesize(transcript: String, preferredAction: CaptureAction? = nil) async throws -> SynthesisResult {
        let endpoint = baseURL.appendingPathComponent("chat/completions")
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload = ChatRequest(
            model: llmModel,
            messages: [
                .init(role: "system", content: Self.systemPrompt(for: preferredAction)),
                .init(role: "user", content: transcript)
            ],
            response_format: .init(type: "json_object"),
            temperature: 0.3
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await session.data(for: request)
        try Self.validate(response, data: data, makeError: PipelineError.synthesisFailed)

        let chat = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = chat.choices.first?.message.content else {
            throw PipelineError.badResponse
        }
        return try Self.parseSynthesis(content, fallbackTranscript: transcript)
    }

    static func systemPrompt(for action: CaptureAction?) -> String {
        let hint: String
        switch action {
        case .todo:
            hint = "The user selected TASK mode. Always respond with type \"checklist\" and extract discrete actionable items."
        case .reminder:
            hint = "The user selected REMINDER mode. Extract any date/time mentioned. Respond with type \"note\" and a concise reminder summary."
        case .request:
            hint = "The user selected REQUEST mode. They want to share a hangout or plan. Respond with type \"note\" summarizing the plan."
        case nil:
            hint = "Infer whether the transcript is a checklist or a note."
        }
        return """
        You are a note summarizer. Analyze the user's transcript.
        \(hint)
        Strip out filler words.

        Respond with a single JSON object and nothing else, using exactly this shape:
        {
          "type": "checklist" | "note",
          "title": "short title (<= 6 words)",
          "summary": "concise structured markdown note (used when type == note)",
          "items": ["checklist string", "..."]
        }
        """
    }

    private static func parseSynthesis(_ content: String, fallbackTranscript: String) throws -> SynthesisResult {
        guard let jsonData = content.data(using: .utf8),
              let envelope = try? JSONDecoder().decode(SynthesisEnvelope.self, from: jsonData) else {
            // Model didn't return clean JSON; treat the raw content as a note.
            return .note(content)
        }

        switch envelope.type {
        case "checklist":
            let items = envelope.items ?? []
            let title = envelope.title?.isEmpty == false ? envelope.title! : "Checklist"
            return items.isEmpty ? .note(envelope.summary ?? fallbackTranscript)
                                 : .checklist(title: title, items: items)
        default:
            let summary = envelope.summary ?? envelope.title ?? fallbackTranscript
            return .note(summary)
        }
    }

    // MARK: Shared

    private static func validate(_ response: URLResponse,
                                 data: Data,
                                 makeError: (String) -> PipelineError) throws {
        guard let http = response as? HTTPURLResponse else { throw PipelineError.badResponse }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw makeError(message)
        }
    }
}

// MARK: - DTOs

private struct TranscriptionResponse: Decodable {
    let text: String
}

private struct ChatRequest: Encodable {
    struct Message: Encodable { let role: String; let content: String }
    struct ResponseFormat: Encodable { let type: String }
    let model: String
    let messages: [Message]
    let response_format: ResponseFormat
    let temperature: Double
}

private struct ChatResponse: Decodable {
    struct Choice: Decodable { let message: Message }
    struct Message: Decodable { let content: String }
    let choices: [Choice]
}

private struct SynthesisEnvelope: Decodable {
    let type: String
    let title: String?
    let summary: String?
    let items: [String]?
}

// MARK: - Data helper

private extension Data {
    mutating func append(_ string: String) {
        if let data = string.data(using: .utf8) { append(data) }
    }
}
