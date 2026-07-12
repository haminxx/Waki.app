import Foundation

/// Decouples App Intents (which must compile into both the app and widget
/// targets) from the app-only `CaptureCoordinator`.
@MainActor
final class CaptureCommandBridge {
    static let shared = CaptureCommandBridge()

    enum Command: String {
        case toggleAudio
        case startAudio
        case stopAudio
    }

    /// Registered by the app target. Receives the command to execute.
    var handler: ((Command) -> Void)?

    private let pendingKey = "WakiPendingCaptureCommand"

    private init() {}

    /// Routes a command to the live handler, or queues it for later.
    func send(_ command: Command) {
        if let handler {
            handler(command)
        } else {
            AppGroup.sharedDefaults.set(command.rawValue, forKey: pendingKey)
        }
    }

    /// Called by the app when it becomes active to drain any queued command.
    func drainPendingCommand() {
        guard let raw = AppGroup.sharedDefaults.string(forKey: pendingKey),
              let command = Command(rawValue: raw) else { return }
        AppGroup.sharedDefaults.removeObject(forKey: pendingKey)
        handler?(command)
    }
}
