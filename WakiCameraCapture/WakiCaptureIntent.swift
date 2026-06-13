import AppIntents
import LockedCameraCapture

/// The capture intent that ties the Locked Camera Capture extension to the app.
/// iOS uses this to launch Waki's camera experience from the Camera Control /
/// Lock Screen. `AppContext` carries no extra payload here.
struct WakiCaptureIntent: CameraCaptureIntent {
    typealias AppContext = WakiCaptureContext

    static let title: LocalizedStringResource = "Capture with Waki"
    static var description = IntentDescription("Opens Waki to capture a video note.")

    func perform() async throws -> some IntentResult {
        .result()
    }
}

/// Minimal context type required by `CameraCaptureIntent`.
struct WakiCaptureContext: Codable, Sendable {
    var startedFromLockScreen: Bool = true
}
