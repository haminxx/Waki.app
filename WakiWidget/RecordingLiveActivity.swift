import SwiftUI
import WidgetKit
import ActivityKit
import AppIntents

/// Dynamic Island presentation for Action Button voice capture: live STT on top,
/// animated waveform bottom-left, and Reminder / Task / Request buttons bottom-right.
struct RecordingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RecordingActivityAttributes.self) { context in
            LockScreenView(state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.85))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            dynamicIsland(for: context.state)
        }
    }

    private func dynamicIsland(for state: RecordingActivityAttributes.ContentState) -> DynamicIsland {
        DynamicIsland {
            DynamicIslandExpandedRegion(.center) {
                if state.phase == .recording {
                    TranscriptPreview(text: state.transcriptPreview)
                        .padding(.horizontal, 4)
                } else {
                    Text(state.phase.title)
                        .font(.system(.subheadline, weight: .semibold))
                        .foregroundStyle(WidgetTheme.primaryText)
                }
            }
            DynamicIslandExpandedRegion(.bottom) {
                ExpandedBottom(state: state)
            }
        } compactLeading: {
            StatusGlyph(phase: state.phase, size: 18)
        } compactTrailing: {
            CompactTrailing(state: state)
        } minimal: {
            StatusGlyph(phase: state.phase, size: 16)
        }
        .keylineTint(WidgetTheme.tint(for: state.phase))
    }
}

// MARK: - Transcript

private struct TranscriptPreview: View {
    let text: String?

    var body: some View {
        Text(displayText)
            .font(.system(.subheadline, weight: .medium))
            .foregroundStyle(WidgetTheme.transcript)
            .lineLimit(2)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentTransition(.numericText())
            .animation(WidgetTheme.spring, value: displayText)
    }

    private var displayText: String {
        guard let text, !text.isEmpty else {
            return "Listening…"
        }
        return text
    }
}

// MARK: - Shared pieces

private struct StatusGlyph: View {
    let phase: CapturePhase
    var size: CGFloat

    var body: some View {
        Image(systemName: WidgetTheme.glyph(for: phase))
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(WidgetTheme.tint(for: phase))
            .symbolEffect(.pulse, isActive: phase == .recording || phase == .processing)
            .contentTransition(.symbolEffect(.replace))
            .animation(WidgetTheme.spring, value: phase)
    }
}

private struct CompactTrailing: View {
    let state: RecordingActivityAttributes.ContentState

    var body: some View {
        switch state.phase {
        case .recording:
            LiveWaveformBars()
                .frame(width: 36, height: 16)
        case .processing:
            ProgressView()
                .progressViewStyle(.circular)
                .tint(WidgetTheme.processing)
        case .saved:
            Image(systemName: "checkmark")
                .font(.system(size: 14, weight: .black))
                .foregroundStyle(WidgetTheme.success)
        case .idle:
            EmptyView()
        }
    }
}

private struct ExpandedBottom: View {
    let state: RecordingActivityAttributes.ContentState

    var body: some View {
        switch state.phase {
        case .recording:
            HStack(alignment: .center, spacing: 10) {
                LiveWaveformBars()
                    .frame(width: 56, height: 22)
                Spacer(minLength: 4)
                CaptureActionButtons(selected: state.selectedAction)
                StopButton()
            }
        case .processing:
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(WidgetTheme.processing)
                Text("Synthesizing your note…")
                    .font(.footnote)
                    .foregroundStyle(WidgetTheme.secondaryText)
            }
        case .saved:
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(WidgetTheme.success)
                Text(state.summaryPreview ?? "Saved to Waki")
                    .font(.footnote)
                    .foregroundStyle(WidgetTheme.primaryText)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
        case .idle:
            EmptyView()
        }
    }
}

private struct CaptureActionButtons: View {
    let selected: CaptureAction?

    var body: some View {
        HStack(spacing: 8) {
            actionButton(.reminder, intent: SelectReminderIntent())
            actionButton(.todo, intent: SelectTodoIntent())
            actionButton(.request, intent: SelectRequestIntent())
        }
    }

    private func actionButton<I: AppIntent>(_ action: CaptureAction, intent: I) -> some View {
        let isSelected = selected == action
        return Button(intent: intent) {
            Image(systemName: action.systemImage)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(isSelected ? Color.black : Color.white.opacity(0.9))
                .frame(width: 34, height: 34)
                .background(
                    Circle()
                        .fill(isSelected ? Color.white : Color.white.opacity(0.14))
                )
        }
        .buttonStyle(.plain)
    }
}

/// Animated waveform bars for the Dynamic Island (matches in-app PulsingWaveform).
private struct LiveWaveformBars: View {
    var barCount: Int = 7

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 2) {
                ForEach(0..<barCount, id: \.self) { index in
                    Capsule(style: .continuous)
                        .fill(WidgetTheme.transcript)
                        .frame(width: 3, height: height(for: index, at: t))
                }
            }
        }
    }

    private func height(for index: Int, at time: TimeInterval) -> CGFloat {
        let phase = Double(index) * 0.65
        let normalized = (sin(time * 5.5 + phase) + 1) / 2
        return 4 + 16 * CGFloat(normalized)
    }
}

private struct StopButton: View {
    var body: some View {
        Button(intent: StopRecordingIntent()) {
            Image(systemName: "stop.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .padding(8)
                .background(WidgetTheme.recording, in: Circle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Lock Screen / banner

private struct LockScreenView: View {
    let state: RecordingActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 14) {
            StatusGlyph(phase: state.phase, size: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(state.phase.title)
                    .font(.system(.headline, weight: .bold))
                    .foregroundStyle(WidgetTheme.primaryText)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(state.phase == .recording ? WidgetTheme.transcript : WidgetTheme.secondaryText)
                    .lineLimit(2)
            }
            Spacer()
            trailing
        }
        .padding(16)
    }

    private var subtitle: String {
        switch state.phase {
        case .idle: "Ready"
        case .recording: state.transcriptPreview ?? "Listening…"
        case .processing: "Synthesizing your note…"
        case .saved: state.summaryPreview ?? "Saved to Waki"
        }
    }

    @ViewBuilder private var trailing: some View {
        switch state.phase {
        case .recording:
            VStack(spacing: 6) {
                LiveWaveformBars()
                    .frame(width: 48, height: 18)
                StopButton()
            }
        case .processing:
            ProgressView().tint(WidgetTheme.processing)
        case .saved:
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(WidgetTheme.success)
        case .idle:
            EmptyView()
        }
    }
}
