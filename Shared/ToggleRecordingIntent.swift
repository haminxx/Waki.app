import Foundation
import AppIntents
import ActivityKit

/// The Action Button entry point. Assign this shortcut to the Action Button:
///   - 1st press: Dynamic Island expands + starts voice STT recording
///   - 2nd press (or Island stop): stops recording, runs STT + LLM, saves a note
///
/// iOS Action Button → Shortcut is a single activation (not a continuous hold).
/// The Dynamic Island provides the extended, press-and-hold *feel* while recording.
///
/// Conforms to `LiveActivityIntent` so it can start/update the Live Activity
/// even when the app is in the background.
struct ToggleRecordingIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Start or Stop Waki Recording"
    static var description = IntentDescription(
        "Starts or stops a Waki voice memo. The Dynamic Island shows live transcription."
    )

    /// Keep the work in our own process (don't force the UI to the foreground).
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        // Only illuminate the Island when starting. A second press should stop.
        if !isAlreadyRecording {
            RecordingActivityBootstrap.ensureRecordingPresented()
        }
        CaptureCommandBridge.shared.send(.toggleAudio)
        return .result()
    }

    private var isAlreadyRecording: Bool {
        Activity<RecordingActivityAttributes>.activities.contains { activity in
            activity.content.state.phase == .recording
        }
    }
}

/// A distinct "stop" intent used by the Dynamic Island's stop button.
struct StopRecordingIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Stop Waki Recording"
    static var description = IntentDescription("Stops the current Waki recording and synthesizes a note.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        CaptureCommandBridge.shared.send(.toggleAudio)
        return .result()
    }
}
