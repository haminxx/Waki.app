import SwiftUI
import WidgetKit
import ActivityKit
import AppIntents

/// Dynamic Island for Action Button push-to-talk + notes list with ▶ playback.
///
/// - Tap / long-press the **minimized** Island → expands to summarized notes;
///   each row shows summary text and a play control for the voice memo.
/// - Action Button press → start recording; press again (release) → save + summarize.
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
            DynamicIslandExpandedRegion(.leading) {
                StatusGlyph(phase: state.phase, size: 20)
                    .padding(.leading, 4)
            }
            DynamicIslandExpandedRegion(.center) {
                expandedCenter(state)
            }
            DynamicIslandExpandedRegion(.bottom) {
                ExpandedBottom(state: state)
            }
            DynamicIslandExpandedRegion(.trailing) {
                if state.phase == .recording {
                    Text(timerInterval: state.startedAt...Date.distantFuture, countsDown: false)
                        .monospacedDigit()
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(WidgetTheme.secondaryText)
                        .frame(width: 44, alignment: .trailing)
                        .padding(.trailing, 6)
                }
            }
        } compactLeading: {
            StatusGlyph(phase: state.phase, size: 18)
        } compactTrailing: {
            CompactTrailing(state: state)
        } minimal: {
            StatusGlyph(phase: state.phase, size: 16)
        }
        .keylineTint(WidgetTheme.tint(for: state.phase))
        .widgetURL(URL(string: "waki://notes"))
    }

    @ViewBuilder
    private func expandedCenter(_ state: RecordingActivityAttributes.ContentState) -> some View {
        switch state.phase {
        case .recording:
            TranscriptPreview(text: state.transcriptPreview)
                .padding(.horizontal, 4)
        case .notes, .saved, .idle:
            Text("Notes")
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(WidgetTheme.primaryText)
        case .processing:
            Text("Saving & summarizing…")
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(WidgetTheme.primaryText)
        }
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
            return "Listening… press Action Button again to save"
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
        case .notes, .idle:
            Image(systemName: "list.bullet")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(WidgetTheme.secondaryText)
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
                    .frame(width: 48, height: 22)
                Text("Release")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(WidgetTheme.secondaryText)
                Spacer(minLength: 4)
                CaptureActionButtons(selected: state.selectedAction)
                // “Let go” control — stops, saves audio, and summarizes.
                StopButton(label: "Save")
            }
        case .processing:
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(WidgetTheme.processing)
                Text("Saving audio & summarizing…")
                    .font(.footnote)
                    .foregroundStyle(WidgetTheme.secondaryText)
            }
        case .saved:
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(WidgetTheme.success)
                    Text(state.summaryPreview ?? "Saved & summarized")
                        .font(.footnote)
                        .foregroundStyle(WidgetTheme.primaryText)
                        .lineLimit(2)
                    Spacer(minLength: 0)
                }
                NotesList(notes: state.recentNotes)
            }
        case .notes, .idle:
            NotesList(notes: state.recentNotes)
        }
    }
}

/// Summarized notes with a ▶ control on the right to play the voice memo.
private struct NotesList: View {
    let notes: [IslandNotePreview]

    var body: some View {
        if notes.isEmpty {
            HStack(spacing: 8) {
                Image(systemName: "note.text")
                    .foregroundStyle(WidgetTheme.secondaryText)
                Text("Hold Action Button to capture a voice note")
                    .font(.caption2)
                    .foregroundStyle(WidgetTheme.secondaryText)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
        } else {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(notes.prefix(4)) { note in
                    NoteRow(note: note)
                }
            }
        }
    }
}

private struct NoteRow: View {
    let note: IslandNotePreview

    var body: some View {
        HStack(spacing: 8) {
            // Tap summary → open the full note.
            Button(intent: OpenIslandNoteIntent(noteID: note.id)) {
                HStack(spacing: 8) {
                    Image(systemName: note.hasVideo ? "video.fill" : "text.alignleft")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(WidgetTheme.transcript)
                        .frame(width: 16)
                    Text(note.listLine)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(WidgetTheme.primaryText)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .buttonStyle(.plain)

            // ▶ play voice audio for this summarized note.
            if note.canPlayAudio {
                Button(intent: PlayVoiceNoteIntent(noteID: note.id)) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(WidgetTheme.transcript.opacity(0.9), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Play voice note")
            } else if note.hasVideo {
                Button(intent: OpenIslandNoteIntent(noteID: note.id)) {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(WidgetTheme.success)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open video note")
            }
        }
        .padding(.vertical, 3)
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
    var label: String = "Stop"

    var body: some View {
        Button(intent: StopRecordingIntent()) {
            HStack(spacing: 4) {
                Image(systemName: "stop.fill")
                    .font(.system(size: 11, weight: .bold))
                Text(label)
                    .font(.system(size: 11, weight: .bold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(WidgetTheme.recording, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Lock Screen / banner

private struct LockScreenView: View {
    let state: RecordingActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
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

            if state.phase == .notes || state.phase == .saved || state.phase == .idle {
                NotesList(notes: state.recentNotes)
            } else if state.phase == .recording {
                HStack {
                    CaptureActionButtons(selected: state.selectedAction)
                    Spacer()
                    StopButton(label: "Save")
                }
            }
        }
        .padding(16)
    }

    private var subtitle: String {
        switch state.phase {
        case .idle: "Tap to browse notes"
        case .recording: state.transcriptPreview ?? "Recording — press Action Button again to save"
        case .processing: "Saving audio & summarizing…"
        case .saved: state.summaryPreview ?? "Saved & summarized"
        case .notes: "Summaries · tap ▶ to play voice"
        }
    }

    @ViewBuilder private var trailing: some View {
        switch state.phase {
        case .recording:
            LiveWaveformBars()
                .frame(width: 48, height: 18)
        case .processing:
            ProgressView().tint(WidgetTheme.processing)
        case .saved:
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(WidgetTheme.success)
        case .notes, .idle:
            Image(systemName: "list.bullet")
                .font(.title3)
                .foregroundStyle(WidgetTheme.transcript)
        }
    }
}
