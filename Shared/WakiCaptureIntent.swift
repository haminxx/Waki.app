import AppIntents
import LockedCameraCapture

/// Camera Control / Lock Screen capture intent. Included in the app, widget,
/// and Locked Camera Capture extension so iOS can route the hardware button
/// into Waki's camera experience.
///
/// When the system launches the **main app** with this intent, we jump straight
/// to the Camera tab and begin recording so the clip can become a looping
/// video for rich notifications.
struct WakiCaptureIntent: CameraCaptureIntent {
    typealias AppContext = WakiCaptureContext

    static let title: LocalizedStringResource = "Capture with Waki"
    static var description = IntentDescription(
        "Opens Waki's camera and starts recording a video note."
    )

    @MainActor
    func perform() async throws -> some IntentResult {
        AppNavigationBridge.requestCameraAndRecord()
        return .result()
    }
}

/// Minimal context type required by `CameraCaptureIntent`.
struct WakiCaptureContext: Codable, Sendable {
    /// Hint that recording should begin as soon as the camera UI is ready.
    var autoStartRecording: Bool = true
    var startedFromLockScreen: Bool = true
}
