import Foundation
import ActivityKit

/// Lock-screen Live Activity for an active to-do / checklist. Separate from the
/// recording activity so checklist progress can persist after voice capture ends.
struct TodoActivityAttributes: ActivityAttributes {
    typealias ContentState = State

    struct ChecklistEntry: Codable, Hashable, Sendable {
        var text: String
        var isDone: Bool
    }

    struct State: Codable, Hashable {
        var title: String
        var items: [ChecklistEntry]
        var updatedAt: Date

        init(title: String, items: [ChecklistEntry], updatedAt: Date = .now) {
            self.title = title
            self.items = items
            self.updatedAt = updatedAt
        }

        var completedCount: Int { items.filter(\.isDone).count }
        var totalCount: Int { items.count }
    }

    var listID: UUID

    init(listID: UUID = UUID()) {
        self.listID = listID
    }
}
