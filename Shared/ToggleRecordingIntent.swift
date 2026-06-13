import Foundation
import AppIntents

/// The Action Button entry point. Pressing the Action Button (assigned to this
/// app's shortcut) toggles background audio capture:
///   - 1st press: start recording + spawn the Live Activity
///   - 2nd press: stop recording + run the processing pipeline
///
/// Conforms to `LiveActivityIntent` so it can start/update the Live Activity
/// even when the app is in the background. Compiled into both the app and widget
/// targets; the real work is dispatched through `CaptureCommandBridge`.
struct ToggleRecordingIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Start or Stop Waki Recording"
    static var description = IntentDescription("Toggles a Waki voice memo and its Live Activity.")

    /// Keep the work in our own process (don't force the UI to the foreground).
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        CaptureCommandBridge.shared.send(.toggleAudio)
        return .result()
    }
}

/// A distinct "stop" intent used by the Dynamic Island's stop button. Toggling
/// while recording stops; this reuses the same bridge command.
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
