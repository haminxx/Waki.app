import Foundation
import AVFoundation

/// A self-contained capture session for the Locked Camera Capture extension.
///
/// The extension runs in a heavily restricted sandbox: no network access, and
/// its container is wiped when suspended. So this only *records* video+audio
/// into the provided hand-off directory; all transcription/synthesis happens in
/// the main app after the recording is forwarded.
final class LockedCaptureCamera: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {
    let session = AVCaptureSession()

    @Published private(set) var isRecording = false
    @Published private(set) var isReady = false

    private let queue = DispatchQueue(label: "com.waki.lockcapture.session")
    private let movieOutput = AVCaptureMovieFileOutput()

    /// Directory whose contents the system forwards to the main app.
    private let outputDirectory: URL
    private var onFinish: ((URL?) -> Void)?

    init(outputDirectory: URL) {
        self.outputDirectory = outputDirectory
        super.init()
    }

    func configureAndStart() {
        queue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .high
            do {
                try self.addInput(.video, position: .back)
                try self.addInput(.audio, position: .unspecified)
                if self.session.canAddOutput(self.movieOutput) {
                    self.session.addOutput(self.movieOutput)
                    if let c = self.movieOutput.connection(with: .video),
                       c.isVideoRotationAngleSupported(90) {
                        c.videoRotationAngle = 90
                    }
                }
                self.session.commitConfiguration()
                self.session.startRunning()
                DispatchQueue.main.async { self.isReady = true }
            } catch {
                self.session.commitConfiguration()
                print("[LockCapture] Configure failed: \(error)")
            }
        }
    }

    private func addInput(_ mediaType: AVMediaType, position: AVCaptureDevice.Position) throws {
        let device: AVCaptureDevice?
        if mediaType == .video {
            device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
                ?? AVCaptureDevice.default(for: .video)
        } else {
            device = AVCaptureDevice.default(for: .audio)
        }
        guard let device else { return }
        let input = try AVCaptureDeviceInput(device: device)
        if session.canAddInput(input) { session.addInput(input) }
    }

    func stop() {
        queue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    // MARK: Recording

    func toggleRecording(onFinish: @escaping (URL?) -> Void) {
        if movieOutput.isRecording {
            stopRecording()
        } else {
            startRecording(onFinish: onFinish)
        }
    }

    private func startRecording(onFinish: @escaping (URL?) -> Void) {
        queue.async { [weak self] in
            guard let self, !self.movieOutput.isRecording else { return }
            self.onFinish = onFinish
            let url = self.outputDirectory
                .appendingPathComponent("lockclip-\(UUID().uuidString).mov")
            self.movieOutput.startRecording(to: url, recordingDelegate: self)
            DispatchQueue.main.async { self.isRecording = true }
        }
    }

    private func stopRecording() {
        queue.async { [weak self] in
            guard let self, self.movieOutput.isRecording else { return }
            self.movieOutput.stopRecording()
        }
    }

    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        let onFinish = self.onFinish
        self.onFinish = nil
        DispatchQueue.main.async { self.isRecording = false }
        onFinish?(error == nil ? outputFileURL : nil)
    }
}
