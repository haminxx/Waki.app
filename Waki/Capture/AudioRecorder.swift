import Foundation
import AVFoundation

/// Wraps `AVAudioRecorder` for voice-memo capture triggered by the Action Button.
/// Configures the shared audio session for background recording so capture keeps
/// running after the intent returns and the app is suspended.
final class AudioRecorder: NSObject, AVAudioRecorderDelegate {
    private var recorder: AVAudioRecorder?
    private(set) var currentURL: URL?
    private var startedAt: Date?

    var isRecording: Bool { recorder?.isRecording ?? false }

    /// Configures and activates the audio session for recording. Safe to call
    /// repeatedly.
    func activateSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord,
                                mode: .spokenAudio,
                                options: [.duckOthers, .allowBluetooth])
        try session.setActive(true, options: [])
    }

    func deactivateSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    /// Begins recording into a fresh m4a file in the shared scratch directory.
    /// Returns the destination URL.
    @discardableResult
    func start() throws -> URL {
        try activateSession()

        let filename = "memo-\(UUID().uuidString).m4a"
        let url = AppGroup.captureScratchDirectory.appendingPathComponent(filename)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder.delegate = self
        recorder.isMeteringEnabled = true
        guard recorder.record() else {
            throw CaptureError.recorderFailedToStart
        }

        self.recorder = recorder
        self.currentURL = url
        self.startedAt = .now
        return url
    }

    /// Stops recording and returns the finished file URL and its duration.
    @discardableResult
    func stop() -> (url: URL, duration: TimeInterval)? {
        guard let recorder, let url = currentURL else { return nil }
        let duration = recorder.currentTime
        recorder.stop()
        self.recorder = nil
        self.startedAt = nil
        deactivateSession()
        let elapsed = duration > 0 ? duration : (startedAt.map { Date.now.timeIntervalSince($0) } ?? 0)
        return (url, elapsed)
    }

    enum CaptureError: LocalizedError {
        case recorderFailedToStart

        var errorDescription: String? {
            switch self {
            case .recorderFailedToStart: "The audio recorder failed to start."
            }
        }
    }
}
