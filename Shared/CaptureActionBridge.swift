import Foundation

/// Persists the user's selected capture action (reminder / task / request) from
/// Dynamic Island buttons into the shared App Group so the main app can read it
/// when recording finishes.
@MainActor
final class CaptureActionBridge {
    static let shared = CaptureActionBridge()

    private let selectedActionKey = "WakiSelectedCaptureAction"

    private init() {}

    var selectedAction: CaptureAction? {
        get {
            guard let raw = AppGroup.sharedDefaults.string(forKey: selectedActionKey) else { return nil }
            return CaptureAction(rawValue: raw)
        }
        set {
            if let newValue {
                AppGroup.sharedDefaults.set(newValue.rawValue, forKey: selectedActionKey)
            } else {
                AppGroup.sharedDefaults.removeObject(forKey: selectedActionKey)
            }
        }
    }

    func clear() {
        selectedAction = nil
    }
}
