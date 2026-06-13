import SwiftUI
import LockedCameraCapture

/// Entry point for the Locked Camera Capture extension (iOS 18). The system
/// instantiates this when the user launches Waki via Camera Control or the Lock
/// Screen, handing us a `LockedCameraCaptureSession`.
@main
struct WakiCameraCaptureExtension: LockedCameraCaptureExtension {
    var body: some LockedCameraCaptureExtensionScene {
        LockedCameraCaptureUIScene { session in
            LockedCaptureView(session: session)
        }
    }
}
