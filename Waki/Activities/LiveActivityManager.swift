import Foundation
import ActivityKit

/// Thin wrapper over ActivityKit that the `CaptureCoordinator` uses to surface
/// capture state in the Dynamic Island. Starting from a background App Intent is
/// permitted because the intent conforms to `LiveActivityIntent`.
@MainActor
final class LiveActivityManager {
    private var activity: Activity<RecordingActivityAttributes>?
    private var startedAt: Date = .now
    private var recentNotes: [IslandNotePreview] = AppNavigationBridge.loadIslandNotes()
    private var notesDismissTask: Task<Void, Never>?

    var isActive: Bool { activity != nil }

    /// Adopts an activity that may already have been started by
    /// `RecordingActivityBootstrap` inside the Action Button intent.
    func adoptExistingIfNeeded() {
        guard activity == nil else { return }
        if let existing = Activity<RecordingActivityAttributes>.activities.first {
            activity = existing
            startedAt = existing.content.state.startedAt
            if !existing.content.state.recentNotes.isEmpty {
                recentNotes = existing.content.state.recentNotes
            }
        }
    }

    /// Publishes the latest notes so a long-press on the compact Island can list them.
    func publishNotes(_ notes: [IslandNotePreview]) {
        recentNotes = Array(notes.prefix(5))
        AppNavigationBridge.saveIslandNotes(recentNotes)

        adoptExistingIfNeeded()
        if activity == nil {
            guard !recentNotes.isEmpty else { return }
            start(phase: .notes)
            return
        }

        let current = activity?.content.state.phase
        let keepPhase = (current == .recording || current == .processing) ? current! : CapturePhase.notes
        update(phase: keepPhase)
    }

    /// Starts a new Live Activity in the given phase (typically `.recording`).
    func start(phase: CapturePhase, selectedAction: CaptureAction? = nil) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            print("[LiveActivity] Live Activities are disabled by the user.")
            return
        }

        notesDismissTask?.cancel()
        adoptExistingIfNeeded()

        guard activity == nil else {
            update(phase: phase, selectedAction: selectedAction)
            return
        }

        startedAt = .now
        let attributes = RecordingActivityAttributes()
        let state = makeState(
            phase: phase,
            selectedAction: selectedAction ?? CaptureActionBridge.shared.selectedAction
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
            if phase == .recording || phase == .notes {
                start(phase: phase, selectedAction: selectedAction)
            }
            return
        }
        let state = makeState(
            phase: phase,
            summary: summary,
            transcript: transcript,
            selectedAction: selectedAction
        )
        Task {
            await activity.update(.init(state: state, staleDate: nil))
        }
    }

    /// After a save, keep the Island alive in `.notes` so long-press shows the list.
    func presentNotesList(summary: String?) {
        update(phase: .notes, summary: summary)
        scheduleNotesDismiss()
    }

    /// Ends and dismisses the current activity.
    func end() async {
        notesDismissTask?.cancel()
        adoptExistingIfNeeded()
        guard let activity else {
            RecordingActivityBootstrap.endAll()
            return
        }
        await activity.end(nil, dismissalPolicy: .immediate)
        self.activity = nil
    }

    private func makeState(
        phase: CapturePhase,
        summary: String? = nil,
        transcript: String? = nil,
        selectedAction: CaptureAction? = nil
    ) -> RecordingActivityAttributes.State {
        RecordingActivityAttributes.State(
            phase: phase,
            summaryPreview: summary.map { String($0.prefix(80)) },
            transcriptPreview: transcript.map { String($0.prefix(160)) },
            selectedAction: selectedAction ?? CaptureActionBridge.shared.selectedAction,
            startedAt: startedAt,
            recentNotes: recentNotes
        )
    }

    private func scheduleNotesDismiss() {
        notesDismissTask?.cancel()
        notesDismissTask = Task {
            // Keep the compact Island available so a tap/long-press can show notes + play.
            try? await Task.sleep(for: .seconds(3600))
            guard !Task.isCancelled else { return }
            await end()
        }
    }
}
