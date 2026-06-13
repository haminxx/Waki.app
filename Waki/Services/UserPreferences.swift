import Foundation

/// User-facing preferences stored in the App Group so extensions can read them.
enum UserPreferences {
    private static var defaults: UserDefaults { AppGroup.sharedDefaults }

    private enum Key {
        static let showTodoLiveActivity = "WakiShowTodoLiveActivity"
        static let lockScreenStyle = "WakiLockScreenStyle"
        static let richNotificationsEnabled = "WakiRichNotificationsEnabled"
        static let connectedFriendsCount = "WakiConnectedFriendsCount"
        static let displayName = "WakiDisplayName"
        static let planTier = "WakiPlanTier"
        static let pinnedNoteID = "WakiPinnedNoteID"
    }

    /// When enabled, active checklists appear on the Lock Screen via Live Activity.
    static var showTodoLiveActivity: Bool {
        get {
            if defaults.object(forKey: Key.showTodoLiveActivity) == nil { return true }
            return defaults.bool(forKey: Key.showTodoLiveActivity)
        }
        set { defaults.set(newValue, forKey: Key.showTodoLiveActivity) }
    }

    /// Controls how checklist progress is shown on the Lock Screen.
    static var lockScreenStyle: LockScreenTodoStyle {
        get {
            guard let raw = defaults.string(forKey: Key.lockScreenStyle),
                  let style = LockScreenTodoStyle(rawValue: raw) else { return .checklist }
            return style
        }
        set { defaults.set(newValue.rawValue, forKey: Key.lockScreenStyle) }
    }

    /// When enabled, camera captures trigger rich local notifications with media.
    static var richNotificationsEnabled: Bool {
        get {
            if defaults.object(forKey: Key.richNotificationsEnabled) == nil { return true }
            return defaults.bool(forKey: Key.richNotificationsEnabled)
        }
        set { defaults.set(newValue, forKey: Key.richNotificationsEnabled) }
    }

    /// Placeholder for connected friends count (social sharing is future work).
    static var connectedFriendsCount: Int {
        get { defaults.integer(forKey: Key.connectedFriendsCount) }
        set { defaults.set(newValue, forKey: Key.connectedFriendsCount) }
    }

    static var displayName: String {
        get {
            let stored = defaults.string(forKey: Key.displayName)
            return stored?.isEmpty == false ? stored! : "Christian Lee"
        }
        set { defaults.set(newValue, forKey: Key.displayName) }
    }

    static var planTier: String {
        get {
            let stored = defaults.string(forKey: Key.planTier)
            return stored?.isEmpty == false ? stored! : "Free Plan"
        }
        set { defaults.set(newValue, forKey: Key.planTier) }
    }

    static var pinnedNoteID: UUID? {
        get {
            guard let raw = defaults.string(forKey: Key.pinnedNoteID) else { return nil }
            return UUID(uuidString: raw)
        }
        set {
            if let newValue {
                defaults.set(newValue.uuidString, forKey: Key.pinnedNoteID)
            } else {
                defaults.removeObject(forKey: Key.pinnedNoteID)
            }
        }
    }
}

enum LockScreenTodoStyle: String, CaseIterable, Identifiable {
    case checklist
    case compact
    case progress

    var id: String { rawValue }

    var title: String {
        switch self {
        case .checklist: "Checklist"
        case .compact: "Compact"
        case .progress: "Progress bar"
        }
    }

    var subtitle: String {
        switch self {
        case .checklist: "Show each item on the Lock Screen"
        case .compact: "Title and completion count only"
        case .progress: "Visual progress ring"
        }
    }
}
