import Foundation

/// What the synthesized note represents. Drives memo vs checklist rendering.
enum NoteKind: String, Codable, CaseIterable, Sendable {
    case note
    case checklist

    var displayName: String {
        switch self {
        case .note: "Note"
        case .checklist: "Checklist"
        }
    }

    var systemImage: String {
        switch self {
        case .note: "text.alignleft"
        case .checklist: "checklist"
        }
    }
}

/// The kind of captured media attached to a note.
enum MediaKind: String, Codable, Sendable {
    case none
    case audio
    case video
}
