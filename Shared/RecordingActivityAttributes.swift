import Foundation
import ActivityKit

/// ActivityKit attributes for the capture Live Activity. Compiled into BOTH the
/// app target (which starts/updates/ends the activity) and the widget target
/// (which renders the Dynamic Island / Lock Screen UI), so it lives in `Shared/`.
struct RecordingActivityAttributes: ActivityAttributes {
    public typealias ContentState = State

    /// Dynamic, frequently-updated portion of the activity.
    public struct State: Codable, Hashable {
        /// Current capture phase, mirrored from `CaptureCoordinator`.
        var phase: CapturePhase
        /// Short preview of the synthesized note, shown in the `saved` state.
        var summaryPreview: String?
        /// Live speech-to-text preview (up to ~2 lines in the Dynamic Island).
        var transcriptPreview: String?
        /// Action selected via Dynamic Island buttons (reminder / task / request).
        var selectedAction: CaptureAction?
        /// When the recording started, for the elapsed-time view.
        var startedAt: Date
        /// Recent notes shown when the minimized Island is long-pressed / expanded.
        var recentNotes: [IslandNotePreview]

        init(
            phase: CapturePhase,
            summaryPreview: String? = nil,
            transcriptPreview: String? = nil,
            selectedAction: CaptureAction? = nil,
            startedAt: Date = .now,
            recentNotes: [IslandNotePreview] = []
        ) {
            self.phase = phase
            self.summaryPreview = summaryPreview
            self.transcriptPreview = transcriptPreview
            self.selectedAction = selectedAction
            self.startedAt = startedAt
            self.recentNotes = recentNotes
        }
    }

    /// Static portion. Captured up front; doesn't change for the activity's life.
    var sessionName: String

    init(sessionName: String = "Waki") {
        self.sessionName = sessionName
    }
}
