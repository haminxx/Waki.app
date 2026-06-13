import SwiftUI
import SwiftData

/// Interactive checklist bound directly to the note's `checklistItems`. Toggling
/// mutates the SwiftData model, which autosaves. Built on SwiftUI `Toggle` with a
/// custom checkbox style for the stark, high-contrast aesthetic.
struct ChecklistView: View {
    @Bindable var note: MemoNote

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(note.checklistItems.enumerated()), id: \.element.id) { index, item in
                Toggle(isOn: $note.checklistItems[index].isDone) {
                    Text(item.text)
                        .font(Theme.Typography.checklist)
                        .strikethrough(item.isDone, color: Theme.Palette.tertiaryText)
                        .foregroundStyle(item.isDone ? Theme.Palette.tertiaryText : Theme.Palette.primaryText)
                }
                .toggleStyle(ChecklistToggleStyle())
                .animation(Motion.snappy, value: item.isDone)
                .onChange(of: item.isDone) { _, _ in
                    TodoLiveActivityManager.shared.update(from: note)
                }
            }
        }
    }
}

/// A square, brutalist checkbox toggle style.
struct ChecklistToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(configuration.isOn ? Theme.Palette.liveGreen : Theme.Palette.stroke, lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if configuration.isOn {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Theme.Palette.liveGreen)
                            .frame(width: 22, height: 22)
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(Color.black)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .scaleEffect(configuration.isOn ? 1.0 : 0.96)

                configuration.label
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        ChecklistView(note: MemoNote.sampleNotes[0])
            .padding()
    }
    .modelContainer(WakiModelContainer.preview())
}
