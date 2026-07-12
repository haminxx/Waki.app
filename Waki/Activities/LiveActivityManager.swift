import Foundation
import ActivityKit

/// Thin wrapper over ActivityKit that the `CaptureCoordinator` uses to surface
/// capture state in the Dynamic Island. Starting from a background App Intent is
/// permitted because the intent conforms to `LiveActivityIntent`.
@MainActor
final class LiveActivityManager {
    private var activity: Activity<RecordingActivityAttributes>?
    private var startedAt: Date = .now

    var isActive: Bool { activity != nil }

    /// Adopts an activity that may already have been started by
    /// `RecordingActivityBootstrap` inside the Action Button intent.
    func adoptExistingIfNeeded() {
        guard activity == nil else { return }
        if let existing = Activity<RecordingActivityAttributes>.activities.first {
            activity = existing
            startedAt = existing.content.state.startedAt
        }
    }

    /// Starts a new Live Activity in the given phase (typically `.recording`).
    func start(phase: CapturePhase, selectedAction: CaptureAction? = nil) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            print("[LiveActivity] Live Activities are disabled by the user.")
            return
        }

        adoptExistingIfNeeded()

        guard activity == nil else {
            update(phase: phase, selectedAction: selectedAction)
            return
        }

        startedAt = .now
        let attributes = RecordingActivityAttributes()
        let state = RecordingActivityAttributes.State(
            phase: phase,
            selectedAction: selectedAction ?? CaptureActionBridge.shared.selectedAction,
            startedAt: startedAt
        )
        do {
            activity = try Activity.request(
                attributes: attributes,
                content: .init(state: state, staleDate: nil)
            )
        } catch {
            print("[LiveActivity] Failed to start: \(error)")
        }
    }

    /// Updates the current activity's phase, transcript preview, and action.
    func update(
        phase: CapturePhase,
        summary: String? = nil,
        transcript: String? = nil,
        selectedAction: CaptureAction? = nil
    ) {
        adoptExistingIfNeeded()
        guard let activity else {
            if phase == .recording { start(phase: phase, selectedAction: selectedAction) }
            return
        }
        let preview = summary.map { String($0.prefix(80)) }
        let transcriptPreview = transcript.map { String($0.prefix(160)) }
        let action = selectedAction ?? CaptureActionBridge.shared.selectedAction
        let state = RecordingActivityAttributes.State(
            phase: phase,
            summaryPreview: preview,
            transcriptPreview: transcriptPreview,
            selectedAction: action,
            startedAt: startedAt
        )
        Task {
            await activity.update(.init(state: state, staleDate: nil))
        }
    }

    /// Ends and dismisses the current activity.
    func end() async {
        adoptExistingIfNeeded()
        guard let activity else {
            RecordingActivityBootstrap.endAll()
            return
        }
        await activity.end(nil, dismissalPolicy: .immediate)
        self.activity = nil
    }
}
