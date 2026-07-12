import SwiftUI
import AVFoundation

/// Drives the full-bleed camera screen: authorization, session lifecycle, and
/// the record/stop toggle that both the on-screen shutter and the hardware
/// Camera Control trigger.
@MainActor
@Observable
final class CameraViewModel {
    let cameraSession = CameraSession()

    var isRecording = false
    var isAuthorized = false
    var didFinish = false
    var elapsed: TimeInterval = 0

    private var timer: Timer?
    private let coordinator: CaptureCoordinator

    init(coordinator: CaptureCoordinator = .shared) {
        self.coordinator = coordinator
    }

    var session: AVCaptureSession { cameraSession.session }

    func onAppear() async {
        isAuthorized = await cameraSession.requestAuthorization()
        guard isAuthorized else { return }
        cameraSession.configure()
        cameraSession.start()
    }

    func onDisappear() {
        if isRecording { stopAndFinish() }
        cameraSession.stop()
        stopTimer()
    }

    /// Single entry point for the shutter button AND the hardware capture event.
    func toggleRecording() {
        if isRecording {
            stopAndFinish()
        } else {
            startRecording()
        }
    }

    /// Starts recording if idle — used by Camera Control auto-start.
    func startRecordingImmediately() {
        guard !isRecording else { return }
        startRecording()
    }

    private func startRecording() {
        cameraSession.startRecording { [weak self] result in
            guard let self else { return }
            Task { @MainActor in self.handleResult(result) }
        }
        isRecording = true
        startTimer()
    }

    private func stopAndFinish() {
        cameraSession.stopRecording()
        isRecording = false
        stopTimer()
    }

    private func handleResult(_ result: Result<CameraSession.RecordedClip, Error>) {
        switch result {
        case .success(let clip):
            coordinator.handleCapturedVideo(at: clip.url, duration: clip.duration)
            didFinish = true
            // Embedded camera tab stays open after a capture so the user can shoot again.
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(400))
                resetFinished()
            }
        case .failure(let error):
            print("[Camera] Recording failed: \(error)")
        }
    }

    private func startTimer() {
        elapsed = 0
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.elapsed += 0.1 }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    var formattedElapsed: String {
        let total = Int(elapsed)
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    func resetFinished() {
        didFinish = false
    }
}
