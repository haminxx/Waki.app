import SwiftUI
import SwiftData

/// Full revisit screen for a captured note: looping video (or audio badge),
/// AI summary, transcript, and checklist items when present.
struct NoteDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Bindable var note: MemoNote

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                mediaHero
                summarySection
                if !note.checklistItems.isEmpty {
                    checklistSection
                }
                if !note.transcript.isEmpty {
                    transcriptSection
                }
                metaRow
            }
            .padding(.horizontal, Theme.Layout.screenPadding)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(Theme.Palette.background.ignoresSafeArea())
        .navigationTitle(note.createdAt.formatted(date: .abbreviated, time: .shortened))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    deleteNote()
                } label: {
                    Image(systemName: "trash")
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: Sections

    @ViewBuilder
    private var mediaHero: some View {
        if note.hasVideo, let url = note.mediaURL {
            LoopingVideoPlayer(url: url)
                .frame(maxWidth: .infinity)
                .frame(height: 280)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Layout.cardRadius, style: .continuous))
                .overlay(alignment: .bottomLeading) {
                    Text("Loop")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.45), in: Capsule())
                        .padding(12)
                }
        } else if note.hasAudio {
            HStack(spacing: 12) {
                Image(systemName: "waveform")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Theme.Palette.liveGreen)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Voice memo")
                        .font(Theme.Typography.title)
                        .foregroundStyle(Theme.Palette.primaryText)
                    if !note.formattedDuration.isEmpty {
                        Text(note.formattedDuration)
                            .font(Theme.Typography.monoCaption)
                            .foregroundStyle(Theme.Palette.secondaryText)
                    }
                }
                Spacer()
            }
            .padding(18)
            .liveCard()
        }
    }

    private var summarySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Summary")
                .font(Theme.Typography.section)
                .foregroundStyle(Theme.Palette.secondaryText)
                .textCase(.uppercase)

            if note.summary.isEmpty {
                Text("No summary yet")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Palette.tertiaryText)
            } else {
                MarkdownText(markdown: note.summary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .liveCard()
    }

    private var checklistSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tasks")
                .font(Theme.Typography.section)
                .foregroundStyle(Theme.Palette.secondaryText)
                .textCase(.uppercase)

            ForEach(Array(note.checklistItems.enumerated()), id: \.element.id) { index, item in
                Button {
                    note.checklistItems[index].isDone.toggle()
                    TodoLiveActivityManager.shared.update(from: note)
                    try? modelContext.save()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isDone ? Theme.Palette.liveGreen : Theme.Palette.tertiaryText)
                        Text(item.text)
                            .font(Theme.Typography.checklist)
                            .foregroundStyle(item.isDone ? Theme.Palette.tertiaryText : Theme.Palette.primaryText)
                            .strikethrough(item.isDone)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .liveCard()
    }

    private var transcriptSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Transcript")
                .font(Theme.Typography.section)
                .foregroundStyle(Theme.Palette.secondaryText)
                .textCase(.uppercase)

            Text(note.transcript)
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Palette.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .liveCard()
    }

    private var metaRow: some View {
        HStack {
            Label(note.noteKind == .checklist ? "Checklist" : "Note", systemImage: note.noteKind == .checklist ? "checklist" : "note.text")
            Spacer()
            if !note.formattedDuration.isEmpty {
                Text(note.formattedDuration)
                    .font(Theme.Typography.monoCaption)
            }
        }
        .font(Theme.Typography.caption)
        .foregroundStyle(Theme.Palette.tertiaryText)
        .padding(.horizontal, 4)
    }

    private func deleteNote() {
        if UserPreferences.pinnedNoteID == note.id {
            UserPreferences.pinnedNoteID = nil
        }
        if let url = note.mediaURL {
            try? FileManager.default.removeItem(at: url)
        }
        modelContext.delete(note)
        try? modelContext.save()
        dismiss()
    }
}
