import Foundation
import AppIntents
import ActivityKit

/// Action Button entry — press-to-talk style:
///   - Press while idle: expand Island + start recording (hold session)
///   - Press again while recording ("let go"): stop, save audio, summarize
///
/// iOS Action Button → Shortcut cannot report continuous finger-down / finger-up,
/// so the second press is the release signal (same as the Island Stop control).
struct ToggleRecordingIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Hold to Record with Waki"
    static var description = IntentDescription(
        "Press to start a voice note; press again to stop, save, and summarize."
    )

    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        if isAlreadyRecording {
            // Release → stop recording, then coordinator saves + summarizes.
            CaptureCommandBridge.shared.send(.stopAudio)
        } else {
            // Press / begin hold → illuminate Island and start mic immediately.
            RecordingActivityBootstrap.ensureRecordingPresented()
            CaptureCommandBridge.shared.send(.startAudio)
        }
        return .result()
    }

    private var isAlreadyRecording: Bool {
        Activity<RecordingActivityAttributes>.activities.contains { activity in
            activity.content.state.phase == .recording
        }
    }
}

/// Island Stop control — same as releasing the Action Button hold.
struct StopRecordingIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Stop Waki Recording"
    static var description = IntentDescription("Stops recording and saves a summarized voice note.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        CaptureCommandBridge.shared.send(.stopAudio)
        return .result()
    }
}
