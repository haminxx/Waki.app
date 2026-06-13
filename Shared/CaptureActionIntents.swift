import AppIntents

/// Selects reminder mode while recording in the Dynamic Island.
struct SelectReminderIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Set Reminder"
    static var description = IntentDescription("Route this capture as a timed reminder.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        CaptureActionBridge.shared.selectedAction = .reminder
        return .result()
    }
}

/// Selects to-do / checklist mode while recording.
struct SelectTodoIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Add Task"
    static var description = IntentDescription("Route this capture as a checklist task.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        CaptureActionBridge.shared.selectedAction = .todo
        return .result()
    }
}

/// Selects request / share mode while recording.
struct SelectRequestIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Send Request"
    static var description = IntentDescription("Share a hangout or plan with connected friends.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult {
        CaptureActionBridge.shared.selectedAction = .request
        return .result()
    }
}
