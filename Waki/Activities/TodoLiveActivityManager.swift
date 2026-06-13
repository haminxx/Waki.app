import Foundation
import ActivityKit

/// Manages the checklist Live Activity shown on the Lock Screen when the user
/// prefers to-do tracking and has active checklist items.
@MainActor
final class TodoLiveActivityManager {
    static let shared = TodoLiveActivityManager()

    private var activity: Activity<TodoActivityAttributes>?

    private init() {}

    var isActive: Bool { activity != nil }

    func startOrUpdate(from note: MemoNote) {
        guard UserPreferences.showTodoLiveActivity else { return }
        guard note.noteKind == .checklist, !note.checklistItems.isEmpty else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let entries = note.checklistItems.map {
            TodoActivityAttributes.ChecklistEntry(text: $0.text, isDone: $0.isDone)
        }
        let state = TodoActivityAttributes.State(
            title: note.summary.isEmpty ? "Tasks" : note.summary,
            items: entries
        )

        if let activity {
            Task { await activity.update(.init(state: state, staleDate: nil)) }
        } else {
            let attributes = TodoActivityAttributes(listID: note.id)
            do {
                activity = try Activity.request(
                    attributes: attributes,
                    content: .init(state: state, staleDate: nil)
                )
            } catch {
                print("[TodoLiveActivity] Failed to start: \(error)")
            }
        }
    }

    func update(from note: MemoNote) {
        startOrUpdate(from: note)
    }

    func end() async {
        guard let activity else { return }
        await activity.end(nil, dismissalPolicy: .default)
        self.activity = nil
    }
}
