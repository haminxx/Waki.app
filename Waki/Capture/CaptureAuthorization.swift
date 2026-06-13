import Foundation
import AVFoundation
import Speech

/// Requests Speech + Microphone authorization before Action Button capture.
enum CaptureAuthorization {
    static func requestAll() async -> Bool {
        let speech = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { status in
                c.resume(returning: status == .authorized)
            }
        }
        let mic = await AVAudioApplication.requestRecordPermission()
        return speech && mic
    }
}
