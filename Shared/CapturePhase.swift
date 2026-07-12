import Foundation

/// The lifecycle of a single capture, mirrored in the Dynamic Island / Live
/// Activity and in the in-app capture bar. Lives in `Shared/` so both the app
/// and the widget extension can reference it.
enum CapturePhase: String, Codable, Hashable, Sendable {
    case idle
    case recording
    case processing
    case saved
    /// Compact Island stays alive; long-press expands to the notes list.
    case notes

    var title: String {
        switch self {
        case .idle: "Ready"
        case .recording: "Recording"
        case .processing: "Synthesizing"
        case .saved: "Saved"
        case .notes: "Notes"
        }
    }
}
