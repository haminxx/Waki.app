import Foundation
import Speech

/// Polls a growing audio file with `SFSpeechURLRecognitionRequest` to produce
/// partial transcripts for the Dynamic Island without competing for the mic with
/// `AVAudioRecorder`.
@MainActor
final class PartialFileTranscriber {
    private var pollTask: Task<Void, Never>?
    private(set) var partialTranscript: String = ""

    var onUpdate: ((String) -> Void)?

    func startPolling(fileURL: URL) {
        stop()
        partialTranscript = ""
        pollTask = Task {
            while !Task.isCancelled {
                await refresh(from: fileURL)
                try? await Task.sleep(for: .milliseconds(900))
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
    }

    /// Final pass after recording ends.
    func finalize(from fileURL: URL) async -> String {
        stop()
        await refresh(from: fileURL)
        return partialTranscript
    }

    private func refresh(from url: URL) async {
        guard FileManager.default.fileExists(atPath: url.path),
              let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US")),
              recognizer.isAvailable else { return }

        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = true

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            recognizer.recognitionTask(with: request) { [weak self] result, error in
                guard let self else {
                    continuation.resume()
                    return
                }
                if let result {
                    Task { @MainActor in
                        self.partialTranscript = result.bestTranscription.formattedString
                        self.onUpdate?(self.partialTranscript)
                    }
                }
                if error != nil || result?.isFinal == true {
                    continuation.resume()
                }
            }
        }
    }
}
