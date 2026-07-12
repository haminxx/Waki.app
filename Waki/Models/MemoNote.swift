import Foundation
import SwiftData

/// The core persisted note. Pairs the synthesized output (summary / checklist)
/// with the raw transcript and a pointer to the looping muted video or audio
/// memo on disk.
///
/// Enums are stored as their raw `String` values (with computed accessors)
/// rather than as SwiftData-backed enums. This sidesteps a few SwiftData enum
/// quirks around predicates/migrations and keeps the schema trivially stable.
@Model
final class MemoNote {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var transcript: String
    var summary: String

    /// Path relative to `AppGroup.mediaDirectory`, or `nil` for text-only notes.
    var mediaPath: String?
    private var mediaKindRaw: String
    private var noteKindRaw: String

    var checklistItems: [ChecklistItem]
    /// Duration of the original capture in seconds.
    var durationSeconds: Double

    init(id: UUID = UUID(),
         createdAt: Date = .now,
         transcript: String = "",
         summary: String = "",
         mediaPath: String? = nil,
         mediaKind: MediaKind = .none,
         noteKind: NoteKind = .note,
         checklistItems: [ChecklistItem] = [],
         durationSeconds: Double = 0) {
        self.id = id
        self.createdAt = createdAt
        self.transcript = transcript
        self.summary = summary
        self.mediaPath = mediaPath
        self.mediaKindRaw = mediaKind.rawValue
        self.noteKindRaw = noteKind.rawValue
        self.checklistItems = checklistItems
        self.durationSeconds = durationSeconds
    }
}

// MARK: - Derived properties

extension MemoNote {
    var noteKind: NoteKind {
        get { NoteKind(rawValue: noteKindRaw) ?? .note }
        set { noteKindRaw = newValue.rawValue }
    }

    var mediaKind: MediaKind {
        get { MediaKind(rawValue: mediaKindRaw) ?? .none }
        set { mediaKindRaw = newValue.rawValue }
    }

    /// Absolute URL of the attached media, if any.
    var mediaURL: URL? {
        guard let mediaPath else { return nil }
        return AppGroup.mediaURL(for: mediaPath)
    }

    var hasVideo: Bool { mediaKind == .video && mediaURL != nil }
    var hasAudio: Bool { mediaKind == .audio && mediaURL != nil }

    /// Compact preview for the Dynamic Island notes list.
    var islandPreview: IslandNotePreview {
        let rawTitle = summary.isEmpty ? transcript : summary
        let cleaned = rawTitle
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "*", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return IslandNotePreview(
            id: id,
            title: cleaned,
            detail: transcript,
            hasVideo: hasVideo,
            hasAudio: hasAudio,
            mediaPath: hasAudio ? mediaPath : nil,
            createdAt: createdAt
        )
    }

    /// Number of completed checklist items, for progress display.
    var completedCount: Int { checklistItems.filter(\.isDone).count }

    var formattedDuration: String {
        guard durationSeconds > 0 else { return "" }
        let total = Int(durationSeconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - Sample data (previews / DEBUG seeding)

extension MemoNote {
    static var sampleNotes: [MemoNote] {
        [
            MemoNote(
                createdAt: .now.addingTimeInterval(-120),
                transcript: "Okay so for the launch I need to finalize the landing page copy, ship the TestFlight build, and email the beta testers before Friday.",
                summary: "Launch prep tasks",
                noteKind: .checklist,
                checklistItems: [
                    ChecklistItem(text: "Finalize landing page copy"),
                    ChecklistItem(text: "Ship the TestFlight build", isDone: true),
                    ChecklistItem(text: "Email the beta testers before Friday")
                ],
                durationSeconds: 14
            ),
            MemoNote(
                createdAt: .now.addingTimeInterval(-3600),
                transcript: "I just walked past this incredible brutalist building downtown, the concrete texture against the morning light was unreal, want to remember it as a reference for the app's aesthetic.",
                summary: "**Design inspiration**\n\nA brutalist building downtown — raw concrete texture against morning light. Save as a reference for the app's *stark, high-contrast* aesthetic.",
                noteKind: .note,
                durationSeconds: 9
            ),
            MemoNote(
                createdAt: .now.addingTimeInterval(-86_400),
                transcript: "Grocery run: oat milk, espresso beans, eggs, sourdough, and those little tomatoes.",
                summary: "Grocery list",
                noteKind: .checklist,
                checklistItems: [
                    ChecklistItem(text: "Oat milk"),
                    ChecklistItem(text: "Espresso beans"),
                    ChecklistItem(text: "Eggs"),
                    ChecklistItem(text: "Sourdough"),
                    ChecklistItem(text: "Cherry tomatoes")
                ],
                durationSeconds: 6
            )
        ]
    }
}
