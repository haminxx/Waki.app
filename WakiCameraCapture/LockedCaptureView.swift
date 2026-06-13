import SwiftUI
import AVKit
import LockedCameraCapture

/// The camera UI shown when the extension launches from the Lock Screen / Camera
/// Control. It MUST present a live camera and adopt capture events, otherwise the
/// system terminates the extension within seconds.
struct LockedCaptureView: View {
    let session: LockedCameraCaptureSession

    @StateObject private var camera: LockedCaptureCamera

    init(session: LockedCameraCaptureSession) {
        self.session = session
        // Record directly into the session content directory; iOS forwards these
        // files to the main app via LockedCameraCaptureManager.sessionContentUpdates.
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

            VStack {
                Spacer()
                shutter
            }
            .padding(.bottom, 36)
        }
        .task { camera.configureAndStart() }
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

    private func handleCapture() {
        camera.toggleRecording { url in
            guard url != nil else { return }
            // Recording finished and now lives in the session content directory.
            // Hand control to the main app to run the (network-bound) pipeline.
            Task { try? await session.openApplication(for: WakiCaptureIntent()) }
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
