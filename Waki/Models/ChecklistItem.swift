import Foundation

/// A single actionable item produced by the LLM synthesis step. Stored as a
/// `Codable` value type inside `MemoNote.checklistItems` (SwiftData persists the
/// array as an encoded attribute, which keeps the model schema simple).
struct ChecklistItem: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var text: String
    var isDone: Bool

    init(id: UUID = UUID(), text: String, isDone: Bool = false) {
        self.id = id
        self.text = text
        self.isDone = isDone
    }
}
