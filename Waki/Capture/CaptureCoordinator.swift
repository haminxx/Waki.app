import Foundation
import SwiftUI
import SwiftData

/// Central capture orchestrator shared across the app, the Action Button intent,
/// and the Live Activity. Owns the high-level capture phase and routes finished
/// recordings into the processing pipeline.
@MainActor
@Observable
final class CaptureCoordinator {
    static let shared = CaptureCoordinator()

    private(set) var phase: CapturePhase = .idle
    private(set) var isRecordingAudio = false
    private(set) var lastSavedSummary: String?
    private(set) var liveTranscript: String = ""

    private let audioRecorder = AudioRecorder()
    private let partialTranscriber = PartialFileTranscriber()
    private var modelContext: ModelContext?
    private let pipeline = PipelineCoordinator()
    private let liveActivity = LiveActivityManager()
    private var transcriptPollTask: Task<Void, Never>?
    private var recordingURL: URL?

    private init() {
        CaptureCommandBridge.shared.handler = { [weak self] command in
            switch command {
            case .toggleAudio: self?.toggleAudioRecording()
            case .startAudio: self?.startAudioRecording()
            case .stopAudio: self?.stopAudioRecording()
            }
        }

        partialTranscriber.onUpdate = { [weak self] text in
            Task { @MainActor in
                self?.liveTranscript = text
            }
        }
    }

    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
        CaptureCommandBridge.shared.drainPendingCommand()
        refreshIslandNotes()
    }

    private var resolvedContext: ModelContext {
        modelContext ?? WakiModelContainer.shared.mainContext
    }

    // MARK: Audio capture (Action Button)

    func toggleAudioRecording() {
        if isRecordingAudio {
            stopAudioRecording()
        } else {
            startAudioRecording()
        }
    }

    func startAudioRecording() {
        guard !isRecordingAudio else { return }
        CaptureActionBridge.shared.selectedAction = nil
        liveTranscript = ""

        Task {
            let authorized = await CaptureAuthorization.requestAll()
            guard authorized else {
                print("[Capture] Speech/mic authorization denied")
                await liveActivity.end()
                setPhase(.idle)
                return
            }
            do {
                let url = try audioRecorder.start()
                recordingURL = url
                isRecordingAudio = true
                setPhase(.recording)
                // Adopt any Island already started by the Action Button intent,
                // then keep it in sync with live STT.
                liveActivity.adoptExistingIfNeeded()
                liveActivity.start(phase: .recording)
                partialTranscriber.startPolling(fileURL: url)
                startTranscriptPolling()
            } catch {
                isRecordingAudio = false
                setPhase(.idle)
                await liveActivity.end()
                print("[Capture] Failed to start audio recording: \(error)")
            }
        }
    }

    func stopAudioRecording() {
        guard isRecordingAudio else { return }

        transcriptPollTask?.cancel()
        transcriptPollTask = nil
        partialTranscriber.stop()

        guard let result = audioRecorder.stop() else {
            isRecordingAudio = false
            recordingURL = nil
            setPhase(.idle)
            return
        }

        isRecordingAudio = false
        recordingURL = nil
        let action = CaptureActionBridge.shared.selectedAction

        Task {
            let transcript = await partialTranscriber.finalize(from: result.url)
            liveTranscript = transcript
            process(
                audioURL: result.url,
                duration: result.duration,
                liveTranscript: transcript,
                action: action
            )
        }
    }

    // MARK: Video capture (Camera Control / Camera tab)

    func handleCapturedVideo(at url: URL, duration: TimeInterval) {
        // Surface processing on the Dynamic Island while STT + LLM run on the clip.
        liveActivity.start(phase: .processing)
        process(videoURL: url, duration: duration, action: CaptureActionBridge.shared.selectedAction)
    }

    // MARK: Pipeline routing

    private func process(
        audioURL: URL,
        duration: TimeInterval,
        liveTranscript: String = "",
        action: CaptureAction?
    ) {
        setPhase(.processing)
        liveActivity.update(phase: .processing, transcript: liveTranscript, selectedAction: action)
        Task { await runPipeline(.audio(audioURL), duration: duration, liveTranscript: liveTranscript, action: action) }
    }

    private func process(videoURL: URL, duration: TimeInterval, action: CaptureAction?) {
        setPhase(.processing)
        liveActivity.update(phase: .processing)
        Task { await runPipeline(.video(videoURL), duration: duration, liveTranscript: "", action: action) }
    }

    private func runPipeline(
        _ input: PipelineInput,
        duration: TimeInterval,
        liveTranscript: String,
        action: CaptureAction?
    ) async {
        let context = resolvedContext
        do {
            let note = try await pipeline.process(input, duration: duration, preferredAction: action)
            if !liveTranscript.isEmpty && note.transcript.isEmpty {
                note.transcript = liveTranscript
            }
            context.insert(note)
            try? context.save()

            await routeAction(action, note: note, input: input)
            await finish(summary: note.summary.isEmpty ? note.transcript : note.summary)
        } catch {
            print("[Capture] Pipeline failed: \(error)")
            await finish(summary: nil)
        }
        CaptureActionBridge.shared.clear()
    }

    private func routeAction(_ action: CaptureAction?, note: MemoNote, input: PipelineInput) async {
        var scheduledTimedAlert = false

        switch action {
        case .reminder:
            await NotificationManager.shared.scheduleReminder(
                title: note.summary.isEmpty ? "Waki Reminder" : note.summary,
                transcript: note.transcript,
                mediaURL: note.mediaURL
            )
            scheduledTimedAlert = true
        case .todo:
            note.noteKind = .checklist
            if note.checklistItems.isEmpty, !note.transcript.isEmpty {
                note.checklistItems = [ChecklistItem(text: note.transcript)]
            }
            TodoLiveActivityManager.shared.startOrUpdate(from: note)
        case .request:
            await NotificationManager.shared.scheduleRequestNotification(
                title: note.summary,
                transcript: note.transcript
            )
        case nil:
            if note.noteKind == .checklist {
                TodoLiveActivityManager.shared.startOrUpdate(from: note)
            }
        }

        // When speech mentions a time ("at 3pm", "tomorrow morning", …), schedule
        // a rich notification that fires then — with the looping video attached.
        let timeSource = [note.transcript, note.summary]
            .filter { !$0.isEmpty }
            .joined(separator: "\n")

        if !scheduledTimedAlert, NotificationManager.mentionsFutureTime(in: timeSource) {
            await NotificationManager.shared.scheduleTimedRichNotificationIfNeeded(
                title: note.summary.isEmpty ? "Waki Reminder" : String(note.summary.prefix(80)),
                body: note.transcript.isEmpty
                    ? "Time mentioned in your capture."
                    : String(note.transcript.prefix(200)),
                transcript: timeSource,
                mediaURL: note.mediaURL
            )
            scheduledTimedAlert = true
        }

        if !scheduledTimedAlert, case .video = input, UserPreferences.richNotificationsEnabled {
            // No time mentioned — still confirm the capture with a short rich alert.
            await NotificationManager.shared.scheduleRichMediaNotification(
                title: "Capture ready",
                body: note.summary.isEmpty ? "Your video note is saved." : note.summary,
                mediaURL: note.mediaURL,
                delay: 3
            )
        }
    }

    private func finish(summary: String?) async {
        lastSavedSummary = summary
        setPhase(.saved)
        refreshIslandNotes()
        liveActivity.update(phase: .saved, summary: summary, transcript: liveTranscript)

        // Brief "Saved", then return to notes list on the Island (tap to expand + play).
        try? await Task.sleep(for: .seconds(1.2))
        liveActivity.presentNotesList(summary: summary)
        setPhase(.idle)
        liveTranscript = ""
    }

    /// Pushes recent SwiftData notes into the Live Activity content state.
    func refreshIslandNotes() {
        let context = resolvedContext
        let descriptor = FetchDescriptor<MemoNote>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        let notes = (try? context.fetch(descriptor)) ?? []
        let previews = notes.prefix(5).map { $0.islandPreview }
        liveActivity.publishNotes(Array(previews))
    }

    private func startTranscriptPolling() {
        transcriptPollTask?.cancel()
        transcriptPollTask = Task {
            while !Task.isCancelled && isRecordingAudio {
                let action = CaptureActionBridge.shared.selectedAction
                liveActivity.update(
                    phase: .recording,
                    transcript: liveTranscript.isEmpty ? nil : liveTranscript,
                    selectedAction: action
                )
                try? await Task.sleep(for: .milliseconds(450))
            }
        }
    }

    private func setPhase(_ newPhase: CapturePhase) {
        withAnimation(Motion.standard) { phase = newPhase }
    }
}
