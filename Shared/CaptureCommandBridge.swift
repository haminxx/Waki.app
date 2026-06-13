import Foundation

/// Decouples App Intents (which must compile into both the app and widget
/// targets) from the app-only `CaptureCoordinator`.
///
/// The main app registers a real handler at process launch. When an intent runs
/// in a context where no handler is registered (e.g. the widget process), the
/// command is persisted to the shared App Group defaults so the app can pick it
/// up the next time it becomes active.
@MainActor
final class CaptureCommandBridge {
    static let shared = CaptureCommandBridge()

    enum Command: String {
        case toggleAudio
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
