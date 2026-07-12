import SwiftUI
import AVKit

/// Full-bleed camera capture screen. Center tab of the app, and the destination
/// when opening via Camera Control — which also auto-starts recording.
struct CameraView: View {
    var embedded: Bool = false
    /// When true on appear, recording begins as soon as the session is ready.
    @Binding var shouldAutoStart: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(CaptureCoordinator.self) private var capture
    @State private var model = CameraViewModel()

    init(embedded: Bool = false, shouldAutoStart: Binding<Bool> = .constant(false)) {
        self.embedded = embedded
        self._shouldAutoStart = shouldAutoStart
    }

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

            if capture.phase == .processing || capture.phase == .saved {
                processingBanner
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .statusBarHidden()
        .task { await prepareAndMaybeAutoStart() }
        .onChange(of: shouldAutoStart) { _, pending in
            if pending {
                Task { await beginAutoStartIfNeeded() }
            }
        }
        .onDisappear { model.onDisappear() }
        .onChange(of: model.didFinish) { _, finished in
            if finished && !embedded { dismiss() }
        }
        .animation(Motion.standard, value: capture.phase)
    }

    private func prepareAndMaybeAutoStart() async {
        await model.onAppear()
        await beginAutoStartIfNeeded()
    }

    private func beginAutoStartIfNeeded() async {
        guard shouldAutoStart else { return }
        shouldAutoStart = false
        guard model.isAuthorized, !model.isRecording else { return }
        // Brief warm-up so AVCaptureSession is running before we hit record.
        try? await Task.sleep(for: .milliseconds(350))
        model.startRecordingImmediately()
    }

    // MARK: Overlay

    private var controlsOverlay: some View {
        VStack {
            topBar
            Spacer()
            VStack(spacing: 12) {
                Text(model.isRecording
                     ? "Recording — speak now. Stop to save a looping clip + summary."
                     : "Camera Control opens here and records immediately.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                shutter
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, embedded ? 96 : 36)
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
            } else {
                Text("Camera")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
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

    private var processingBanner: some View {
        VStack {
            HStack(spacing: 8) {
                if capture.phase == .processing {
                    ProgressView().tint(.white)
                    Text("Summarizing voice + saving loop…")
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.Palette.liveGreen)
                    Text("Saved — revisit from Notes")
                }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .liquidGlass(cornerRadius: 16)
            .padding(.top, 56)
            Spacer()
        }
    }

    private var permissionDenied: some View {
        VStack(spacing: 12) {
            Image(systemName: "video.slash.fill")
                .font(.system(size: 40))
                .foregroundStyle(.white.opacity(0.7))
            Text("Camera & microphone access needed")
                .font(Theme.Typography.title)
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
    CameraView(embedded: true, shouldAutoStart: .constant(true))
        .environment(CaptureCoordinator.shared)
}
