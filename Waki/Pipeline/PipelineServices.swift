import Foundation

/// Provider-agnostic speech-to-text. Swap implementations (OpenAI, Groq,
/// on-device `Speech`, etc.) without touching the coordinator.
protocol TranscriptionService: Sendable {
    /// Transcribes the audio file at `url` to plain text.
    func transcribe(audioURL url: URL) async throws -> String
}

/// Provider-agnostic note synthesis. Takes a raw transcript and returns a
/// structured result (markdown note or checklist).
protocol SummarizationService: Sendable {
    func synthesize(transcript: String, preferredAction: CaptureAction?) async throws -> SynthesisResult
}

/// The structured output of the LLM synthesis step.
struct SynthesisResult: Sendable {
    var kind: NoteKind
    var summary: String
    var checklistItems: [String]

    static func note(_ markdown: String) -> SynthesisResult {
        SynthesisResult(kind: .note, summary: markdown, checklistItems: [])
    }

    static func checklist(title: String, items: [String]) -> SynthesisResult {
        SynthesisResult(kind: .checklist, summary: title, checklistItems: items)
    }
}

/// Input to the pipeline: either a standalone audio memo or a captured video
/// (whose audio is extracted and which becomes the looping visual).
enum PipelineInput {
    case audio(URL)
    case video(URL)
}

enum PipelineError: LocalizedError {
    case missingCredentials
    case transcriptionFailed(String)
    case synthesisFailed(String)
    case badResponse

    var errorDescription: String? {
        switch self {
        case .missingCredentials: "No API key configured."
        case .transcriptionFailed(let m): "Transcription failed: \(m)"
        case .synthesisFailed(let m): "Synthesis failed: \(m)"
        case .badResponse: "Unexpected response from the server."
        }
    }
}
