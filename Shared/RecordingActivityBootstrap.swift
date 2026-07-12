import Foundation
import ActivityKit

/// Starts or updates the capture Live Activity from App Intent code that lives
/// in both the app and widget targets. Used so the Dynamic Island appears
/// immediately on Action Button press — even before the app's
/// `CaptureCoordinator` finishes waking up and attaching the microphone.
@MainActor
enum RecordingActivityBootstrap {
    /// Ensures a Live Activity is visible in the Dynamic Island for recording.
    static func ensureRecordingPresented(transcript: String? = nil) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let state = RecordingActivityAttributes.ContentState(
            phase: .recording,
            transcriptPreview: transcript.map { String($0.prefix(160)) },
            selectedAction: CaptureActionBridge.shared.selectedAction,
            startedAt: Date.now,
            recentNotes: AppNavigationBridge.loadIslandNotes()
        )

        if let existing = Activity<RecordingActivityAttributes>.activities.first {
            Task {
                await existing.update(.init(state: state, staleDate: nil))
            }
            return
        }

        do {
            _ = try Activity.request(
                attributes: RecordingActivityAttributes(),
                content: .init(state: state, staleDate: nil)
            )
        } catch {
            print("[LiveActivity] Bootstrap failed: \(error)")
        }
    }

    /// Ends every active recording activity (used when stopping from the Island).
    static func endAll() {
        for activity in Activity<RecordingActivityAttributes>.activities {
            Task {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
