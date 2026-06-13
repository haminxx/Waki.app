import SwiftUI
import SwiftData

@MainActor
@Observable
final class FeedViewModel {
    var mode: NoteMode = .todo
    var draftText = ""
    var sessionStartedAt = Date.now

    /// Primary checklist shown in the main card.
    func activeTodo(from notes: [MemoNote]) -> MemoNote? {
        if let id = UserPreferences.pinnedNoteID,
           let pinned = notes.first(where: { $0.id == id && $0.noteKind == .checklist }) {
            return pinned
        }
        return notes.first { $0.noteKind == .checklist && $0.completedCount < $0.checklistItems.count }
            ?? notes.first { $0.noteKind == .checklist }
    }

    /// Primary memo shown in memo mode.
    func activeMemo(from notes: [MemoNote]) -> MemoNote? {
        notes.first { $0.noteKind == .note }
    }

    func notes(for mode: NoteMode, in all: [MemoNote]) -> [MemoNote] {
        all.filter { $0.noteKind == mode.noteKind }
    }

    func totalTasks(in notes: [MemoNote]) -> Int {
        notes.filter { $0.noteKind == .checklist }.flatMap(\.checklistItems).count
    }

    func completedTasks(in notes: [MemoNote]) -> Int {
        notes.filter { $0.noteKind == .checklist }.flatMap(\.checklistItems).filter(\.isDone).count
    }

    func addDraft(to note: MemoNote?, mode: NoteMode, context: ModelContext, allNotes: [MemoNote]) {
        let text = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        draftText = ""

        switch mode {
        case .todo:
            let target = note ?? makeNote(kind: .checklist, context: context)
            target.checklistItems.append(ChecklistItem(text: text))
            target.noteKind = .checklist
            TodoLiveActivityManager.shared.startOrUpdate(from: target)
        case .memo:
            let target = note ?? makeNote(kind: .note, context: context)
            target.summary = text
            target.transcript = text
        }
        try? context.save()
    }

    func delete(_ note: MemoNote, in context: ModelContext) {
        if UserPreferences.pinnedNoteID == note.id { UserPreferences.pinnedNoteID = nil }
        if let url = note.mediaURL { try? FileManager.default.removeItem(at: url) }
        context.delete(note)
        try? context.save()
    }

    func clearCompleted(in note: MemoNote) {
        note.checklistItems.removeAll(where: \.isDone)
        TodoLiveActivityManager.shared.update(from: note)
    }

    private func makeNote(kind: NoteKind, context: ModelContext) -> MemoNote {
        let note = MemoNote(noteKind: kind)
        context.insert(note)
        return note
    }
}
