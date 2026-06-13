import SwiftUI
import AVKit

/// Full-bleed camera capture screen. Shown as the center tab or from Camera Control.
struct CameraView: View {
    var embedded: Bool = false

    @Environment(\.dismiss) private var dismiss
    @State private var model = CameraViewModel()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if model.isAuthorized {
                CameraPreview(session: model.session)
                    .ignoresSafeArea()
                    .onCameraCaptureEvent { event in
                        if event.phase == .ended {
                            model.toggleRecording()
                        }
                    }
            } else {
                permissionDenied
            }

            controlsOverlay
        }
        .statusBarHidden()
        .task { await model.onAppear() }
        .onDisappear { model.onDisappear() }
        .onChange(of: model.didFinish) { _, finished in
            if finished && !embedded { dismiss() }
        }
    }

    // MARK: Overlay

    private var controlsOverlay: some View {
        VStack {
            topBar
            Spacer()
            shutter
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 36)
    }

    private var topBar: some View {
        HStack {
            if !embedded {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .liquidGlass(cornerRadius: 20)
                }
                .buttonStyle(.plain)
            }

            Spacer()

            if model.isRecording {
                HStack(spacing: 8) {
                    PulsingDot(color: Theme.Palette.recording, size: 9)
                    Text(model.formattedElapsed)
                        .font(Theme.Typography.monoCaption)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .liquidGlass(cornerRadius: 18)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(Motion.standard, value: model.isRecording)
    }

    private var shutter: some View {
        Button {
            model.toggleRecording()
        } label: {
            ZStack {
                Circle()
                    .strokeBorder(.white, lineWidth: 4)
                    .frame(width: 78, height: 78)
                RoundedRectangle(cornerRadius: model.isRecording ? 8 : 31, style: .continuous)
                    .fill(Theme.Palette.recording)
                    .frame(width: model.isRecording ? 34 : 62,
                           height: model.isRecording ? 34 : 62)
            }
        }
        .buttonStyle(.plain)
        .animation(Motion.bouncy, value: model.isRecording)
        .accessibilityLabel(model.isRecording ? "Stop recording" : "Start recording")
    }

    private var permissionDenied: some View {
        VStack(spacing: 12) {
            Image(systemName: "video.slash.fill")
                .font(.system(size: 40))
                .foregroundStyle(.white.opacity(0.7))
            Text("Camera & microphone access needed")
                .font(Theme.Typography.headline)
                .foregroundStyle(.white)
            Text("Enable access in Settings to capture video notes.")
                .font(Theme.Typography.caption)
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
            Button("Close") { if embedded { model.resetFinished() } else { dismiss() } }
                .padding(.top, 8)
                .tint(Theme.Palette.accent)
        }
        .padding(40)
    }
}

#Preview {
    CameraView()
}
