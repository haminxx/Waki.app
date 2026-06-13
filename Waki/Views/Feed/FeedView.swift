import SwiftUI
import SwiftData

/// LiveNote-style home: live status bar, main todo/memo card, mode toggle, action tiles.
struct FeedView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(CaptureCoordinator.self) private var capture
    @Query(sort: \MemoNote.createdAt, order: .reverse) private var notes: [MemoNote]
    @State private var model = FeedViewModel()
    @State private var showCamera = false

    private var isLive: Bool {
        capture.isRecordingAudio || UserPreferences.showTodoLiveActivity && model.activeTodo(from: notes) != nil
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                LiveStatusBar(
                    isLive: isLive,
                    elapsed: Date.now.timeIntervalSince(model.sessionStartedAt),
                    onRefresh: { model.sessionStartedAt = .now }
                )

                if capture.phase == .processing || capture.phase == .saved {
                    captureBanner
                }

                mainCard

                ModeToggle(mode: $model.mode)

                actionTiles
            }
            .padding(.horizontal, Theme.Layout.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .fullScreenCover(isPresented: $showCamera) {
            CameraView()
        }
    }

    // MARK: Main card

    @ViewBuilder
    private var mainCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            syncPill
                .padding(.bottom, 16)

            if model.mode == .todo {
                todoContent
            } else {
                memoContent
            }

            cardToolbar
                .padding(.top, 12)

            taskInput
                .padding(.top, 14)
        }
        .padding(16)
        .liveCard()
    }

    private var syncPill: some View {
        HStack(spacing: 6) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 11, weight: .semibold))
            Text("Sync with Reminders")
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundStyle(Theme.Palette.secondaryText)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Theme.Palette.cardElevated, in: Capsule())
    }

    @ViewBuilder
    private var todoContent: some View {
        if let note = model.activeTodo(from: notes), !note.checklistItems.isEmpty {
            VStack(spacing: 0) {
                ForEach(Array(note.checklistItems.enumerated()), id: \.element.id) { index, item in
                    TodoRow(item: item) {
                        note.checklistItems[index].isDone.toggle()
                        TodoLiveActivityManager.shared.update(from: note)
                        try? modelContext.save()
                    }
                    if index < note.checklistItems.count - 1 {
                        Divider().overlay(Theme.Palette.stroke).padding(.leading, 36)
                    }
                }
            }
        } else {
            emptyCard(message: "No tasks yet", hint: "Type below or use the Action Button")
        }
    }

    @ViewBuilder
    private var memoContent: some View {
        if let note = model.activeMemo(from: notes), !note.summary.isEmpty || !note.transcript.isEmpty {
            Text(note.summary.isEmpty ? note.transcript : note.summary)
                .font(.body)
                .foregroundStyle(Theme.Palette.primaryText)
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            emptyCard(message: "No memo yet", hint: "Capture with the Action Button or type below")
        }
    }

    private func emptyCard(message: String, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(message)
                .font(.headline)
                .foregroundStyle(Theme.Palette.primaryText)
            Text(hint)
                .font(.subheadline)
                .foregroundStyle(Theme.Palette.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }

    private var cardToolbar: some View {
        HStack(spacing: 18) {
            Image(systemName: "arrow.up.arrow.down")
                .font(.system(size: 15))
            HStack(spacing: 4) {
                Image(systemName: "checkmark")
                Text("\(model.completedTasks(in: notes))")
                    .monospacedDigit()
            }
            Image(systemName: "trash")
                .onTapGesture {
                    if let note = model.activeTodo(from: notes) {
                        model.clearCompleted(in: note)
                        try? modelContext.save()
                    }
                }
            Image(systemName: "doc.on.doc")
            Spacer()
            Button { capture.toggleAudioRecording() } label: {
                Image(systemName: capture.isRecordingAudio ? "mic.fill" : "mic")
                    .foregroundStyle(capture.isRecordingAudio ? Theme.Palette.recording : Theme.Palette.secondaryText)
            }
            .buttonStyle(.plain)
        }
        .font(.system(size: 15, weight: .medium))
        .foregroundStyle(Theme.Palette.tertiaryText)
    }

    private var taskInput: some View {
        HStack(spacing: 10) {
            TextField(model.mode == .todo ? "Tap here to add task" : "Tap here to add memo", text: $model.draftText, axis: .vertical)
                .font(.body)
                .foregroundStyle(Theme.Palette.primaryText)
                .lineLimit(1...3)

            Button {
                model.addDraft(
                    to: model.mode == .todo ? model.activeTodo(from: notes) : model.activeMemo(from: notes),
                    mode: model.mode,
                    context: modelContext,
                    allNotes: notes
                )
            } label: {
                Image(systemName: model.mode == .todo ? "bell" : "arrow.up.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(Theme.Palette.liveGreen)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Theme.Palette.cardElevated, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: Action tiles

    private var actionTiles: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(spacing: 10) {
                ActionTile(title: "Photo", subtitle: "Select", systemImage: "camera.fill") {
                    showCamera = true
                }
                .frame(height: 110)

                ActionTile(title: "Links", subtitle: "View List", systemImage: "link", tint: Theme.Palette.liveGreen) {}
                    .frame(height: 110)
            }

            calendarTile
                .frame(height: 230)
        }
    }

    private var calendarTile: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Date.now.formatted(.dateTime.weekday(.abbreviated).day()))
                .font(.system(.title2, weight: .bold))
                .foregroundStyle(Theme.Palette.primaryText)
            Text("No events")
                .font(.subheadline)
                .foregroundStyle(Theme.Palette.secondaryText)
                .padding(.top, 4)
            Spacer()
            Toggle("", isOn: .constant(false))
                .labelsHidden()
                .tint(Theme.Palette.liveGreen)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .liveCard(radius: Theme.Layout.tileRadius)
    }

    private var captureBanner: some View {
        HStack(spacing: 8) {
            if capture.phase == .processing {
                ProgressView().tint(Theme.Palette.processing)
                Text("Synthesizing…")
            } else {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.Palette.liveGreen)
                Text("Saved")
            }
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(Theme.Palette.primaryText)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .liveCard(radius: 12)
    }
}

// MARK: - Todo row

private struct TodoRow: View {
    let item: ChecklistItem
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Button(action: onToggle) {
                Circle()
                    .strokeBorder(item.isDone ? Theme.Palette.liveGreen : Theme.Palette.tertiaryText, lineWidth: 2)
                    .background(item.isDone ? Theme.Palette.liveGreen.opacity(0.2) : .clear, in: Circle())
                    .frame(width: 26, height: 26)
                    .overlay {
                        if item.isDone {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Theme.Palette.liveGreen)
                        }
                    }
            }
            .buttonStyle(.plain)

            Text(item.text)
                .font(Theme.Typography.task)
                .foregroundStyle(item.isDone ? Theme.Palette.tertiaryText : Theme.Palette.primaryText)
                .strikethrough(item.isDone)
                .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "ellipsis")
                .font(.system(size: 14))
                .foregroundStyle(Theme.Palette.tertiaryText)
        }
        .padding(.vertical, 12)
    }
}

#Preview {
    FeedView()
        .environment(CaptureCoordinator.shared)
        .modelContainer(WakiModelContainer.preview())
        .background(Theme.Palette.background)
}
