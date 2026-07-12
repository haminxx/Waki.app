import SwiftUI
import AVKit
import LockedCameraCapture

/// Lock Screen / Camera Control entry UI. As soon as the extension is ready it
/// hands off to the main app's Camera tab and requests auto-start recording so
/// the clip becomes a looping video for rich notifications.
struct LockedCaptureView: View {
    let session: LockedCameraCaptureSession

    @StateObject private var camera: LockedCaptureCamera
    @State private var didHandoff = false

    init(session: LockedCameraCaptureSession) {
        self.session = session
        let dir = session.sessionContentURL
        _camera = StateObject(wrappedValue: LockedCaptureCamera(outputDirectory: dir))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            LockedPreview(session: camera.session)
                .ignoresSafeArea()
                .onCameraCaptureEvent { event in
                    if event.phase == .ended { handleCapture() }
                }

            VStack(spacing: 16) {
                Spacer()
                Text(didHandoff ? "Opening Waki Camera…" : "Camera Control")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                shutter
            }
            .padding(.bottom, 36)
        }
        .task {
            camera.configureAndStart()
            await handoffToAppCamera()
        }
        .onDisappear { camera.stop() }
    }

    private var shutter: some View {
        Button(action: handleCapture) {
            ZStack {
                Circle().strokeBorder(.white, lineWidth: 4).frame(width: 78, height: 78)
                RoundedRectangle(cornerRadius: camera.isRecording ? 8 : 31, style: .continuous)
                    .fill(Color.red)
                    .frame(width: camera.isRecording ? 34 : 62,
                           height: camera.isRecording ? 34 : 62)
            }
        }
        .buttonStyle(.plain)
        .animation(.spring(duration: 0.4, bounce: 0.3), value: camera.isRecording)
    }

    /// Preferred Camera Control path: unlock → main app Camera tab → record now.
    private func handoffToAppCamera() async {
        guard !didHandoff else { return }
        didHandoff = true
        AppNavigationBridge.requestCameraAndRecord()
        do {
            let activity = NSUserActivity(activityType: NSUserActivityTypeLockedCameraCapture)
            activity.title = "Waki Camera"
            activity.userInfo = ["waki.action": "cameraRecord"]
            try await session.openApplication(for: activity)
        } catch {
            print("[LockedCapture] openApplication failed: \(error)")
            // Fall back to in-extension recording if the app can't open.
            didHandoff = false
        }
    }

    private func handleCapture() {
        camera.toggleRecording { url in
            guard url != nil else { return }
            AppNavigationBridge.requestCameraAndRecord()
            Task {
                let activity = NSUserActivity(activityType: NSUserActivityTypeLockedCameraCapture)
                activity.userInfo = ["waki.action": "cameraRecord"]
                try? await session.openApplication(for: activity)
            }
        }
    }
}

/// Minimal preview layer for the extension (the app's `CameraPreview` lives in a
/// different target, so it's reimplemented here).
private struct LockedPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override static var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
