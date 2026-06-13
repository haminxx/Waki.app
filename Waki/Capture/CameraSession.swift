import Foundation
import AVFoundation
import Combine

/// Manages an `AVCaptureSession` that records video + audio to a file. Designed
/// to be driven both by on-screen controls and by hardware capture events.
final class CameraSession: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {
    let session = AVCaptureSession()

    @Published private(set) var isRecording = false
    @Published private(set) var isConfigured = false
    @Published private(set) var setupFailed = false

    private let sessionQueue = DispatchQueue(label: "com.waki.camera.session")
    private let movieOutput = AVCaptureMovieFileOutput()
    private var videoDeviceInput: AVCaptureDeviceInput?

    private var recordingStartTime: Date?
    private var completion: ((Result<RecordedClip, Error>) -> Void)?

    struct RecordedClip {
        let url: URL
        let duration: TimeInterval
    }

    // MARK: Authorization

    func requestAuthorization() async -> Bool {
        let video = await Self.authorize(for: .video)
        let audio = await Self.authorize(for: .audio)
        return video && audio
    }

    private static func authorize(for media: AVMediaType) async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: media) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: media)
        default: return false
        }
    }

    // MARK: Configuration

    func configure() {
        sessionQueue.async { [weak self] in
            guard let self, !self.isConfigured else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .high

            do {
                try self.addVideoInput()
                try self.addAudioInput()
                try self.addMovieOutput()
                self.session.commitConfiguration()
                DispatchQueue.main.async { self.isConfigured = true }
            } catch {
                self.session.commitConfiguration()
                DispatchQueue.main.async { self.setupFailed = true }
                print("[Camera] Configuration failed: \(error)")
            }
        }
    }

    private func addVideoInput() throws {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
            ?? AVCaptureDevice.default(for: .video) else {
            throw CameraError.noCamera
        }
        let input = try AVCaptureDeviceInput(device: device)
        guard session.canAddInput(input) else { throw CameraError.cannotAddInput }
        session.addInput(input)
        videoDeviceInput = input
    }

    private func addAudioInput() throws {
        guard let device = AVCaptureDevice.default(for: .audio) else { return }
        let input = try AVCaptureDeviceInput(device: device)
        if session.canAddInput(input) { session.addInput(input) }
    }

    private func addMovieOutput() throws {
        guard session.canAddOutput(movieOutput) else { throw CameraError.cannotAddOutput }
        session.addOutput(movieOutput)
        if let connection = movieOutput.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90 // portrait
        }
    }

    // MARK: Lifecycle

    func start() {
        sessionQueue.async { [weak self] in
            guard let self, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    // MARK: Recording

    func toggleRecording(completion: @escaping (Result<RecordedClip, Error>) -> Void) {
        if movieOutput.isRecording {
            stopRecording()
        } else {
            startRecording(completion: completion)
        }
    }

    func startRecording(completion: @escaping (Result<RecordedClip, Error>) -> Void) {
        sessionQueue.async { [weak self] in
            guard let self, !self.movieOutput.isRecording else { return }
            self.completion = completion
            let url = AppGroup.captureScratchDirectory
                .appendingPathComponent("clip-\(UUID().uuidString).mov")
            self.recordingStartTime = .now
            self.movieOutput.startRecording(to: url, recordingDelegate: self)
            DispatchQueue.main.async { self.isRecording = true }
        }
    }

    func stopRecording() {
        sessionQueue.async { [weak self] in
            guard let self, self.movieOutput.isRecording else { return }
            self.movieOutput.stopRecording()
        }
    }

    // MARK: AVCaptureFileOutputRecordingDelegate

    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        let duration = recordingStartTime.map { Date.now.timeIntervalSince($0) } ?? 0
        let completion = self.completion
        self.completion = nil
        DispatchQueue.main.async { self.isRecording = false }

        if let error {
            completion?(.failure(error))
        } else {
            completion?(.success(RecordedClip(url: outputFileURL, duration: duration)))
        }
    }

    enum CameraError: LocalizedError {
        case noCamera, cannotAddInput, cannotAddOutput

        var errorDescription: String? {
            switch self {
            case .noCamera: "No camera device is available."
            case .cannotAddInput: "Unable to add a capture input."
            case .cannotAddOutput: "Unable to add the movie output."
            }
        }
    }
}
