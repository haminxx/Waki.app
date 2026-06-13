import Foundation

/// Orchestrates the end-to-end processing of a capture into a `MemoNote`:
///
///   media prep -> transcription -> synthesis -> MemoNote
///
/// Builds (but does not insert) the `MemoNote`; the caller owns persistence so
/// SwiftData mutations stay on the main actor. Degrades gracefully when no API
/// key is configured by saving the raw audio/video with an empty summary.
struct PipelineCoordinator {
    private let mediaProcessor = MediaProcessor()
    private let configuration: APIConfiguration

    init(configuration: APIConfiguration = .current) {
        self.configuration = configuration
    }

    private var services: (stt: TranscriptionService, llm: SummarizationService)? {
        guard configuration.hasCredentials else { return nil }
        switch configuration.provider {
        case .openai:
            let service = OpenAIService(
                apiKey: configuration.openAIKey,
                sttModel: configuration.sttModel,
                llmModel: configuration.llmModel
            )
            return (service, service)
        }
    }

    /// Processes a capture and returns a fully populated (unsaved) `MemoNote`.
    func process(
        _ input: PipelineInput,
        duration: TimeInterval,
        preferredAction: CaptureAction? = nil
    ) async throws -> MemoNote {
        // 1. Prepare media: relative video path (looping GIF) + audio for STT.
        let prepared = try await prepareMedia(for: input)

        // 2. No credentials -> save what we have without transcription.
        guard let services else {
            return MemoNote(
                transcript: "",
                summary: "",
                mediaPath: prepared.videoRelativePath,
                mediaKind: prepared.mediaKind,
                noteKind: .note,
                durationSeconds: duration
            )
        }

        // 3. Transcribe.
        let transcript = try await services.stt.transcribe(audioURL: prepared.audioURL)

        // 4. Synthesize (fall back to a plain note if the LLM step fails).
        let synthesis: SynthesisResult
        do {
            synthesis = try await services.llm.synthesize(
                transcript: transcript,
                preferredAction: preferredAction
            )
        } catch {
            print("[Pipeline] Synthesis failed, saving raw transcript: \(error)")
            synthesis = Self.fallbackSynthesis(transcript: transcript, action: preferredAction)
        }

        // 5. Build the note.
        let items = synthesis.checklistItems.map { ChecklistItem(text: $0) }
        let note = MemoNote(
            transcript: transcript,
            summary: synthesis.summary,
            mediaPath: prepared.videoRelativePath,
            mediaKind: prepared.mediaKind,
            noteKind: synthesis.kind,
            checklistItems: items,
            durationSeconds: duration
        )

        // 6. Tidy up scratch audio for video captures (the looping mp4 is kept).
        if case .video = input {
            try? FileManager.default.removeItem(at: prepared.audioURL)
        }
        return note
    }

    private static func fallbackSynthesis(transcript: String, action: CaptureAction?) -> SynthesisResult {
        switch action {
        case .todo:
            return .checklist(title: "Tasks", items: [transcript])
        case .reminder:
            return .note("**Reminder**\n\n\(transcript)")
        case .request:
            return .note("**Hangout plan**\n\n\(transcript)")
        case nil:
            return .note(transcript)
        }
    }

    // MARK: Media preparation

    private struct PreparedMedia {
        let audioURL: URL
        let videoRelativePath: String?
        let mediaKind: MediaKind
    }

    private func prepareMedia(for input: PipelineInput) async throws -> PreparedMedia {
        switch input {
        case .audio(let url):
            // Persist the audio memo itself into the media directory so it can
            // be replayed from the feed.
            let stored = try persistAudioMemo(url)
            return PreparedMedia(audioURL: stored.audioURL,
                                 videoRelativePath: stored.relativePath,
                                 mediaKind: .audio)

        case .video(let url):
            let loopingPath = try await mediaProcessor.makeLoopingVideo(from: url)
            let audioURL = try await mediaProcessor.extractAudio(from: url)
            try? FileManager.default.removeItem(at: url) // remove original capture
            return PreparedMedia(audioURL: audioURL,
                                 videoRelativePath: loopingPath,
                                 mediaKind: .video)
        }
    }

    /// Moves a recorded audio memo into the shared media directory and returns
    /// both its absolute URL (for STT) and its relative path (for storage).
    private func persistAudioMemo(_ scratchURL: URL) throws -> (audioURL: URL, relativePath: String) {
        let filename = "memo-\(UUID().uuidString).m4a"
        let destination = AppGroup.mediaDirectory.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.moveItem(at: scratchURL, to: destination)
        return (destination, filename)
    }
}
