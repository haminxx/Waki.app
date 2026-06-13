import SwiftUI
import WidgetKit
import ActivityKit

/// Lock Screen Live Activity for active to-do / checklist lists.
struct TodoLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TodoActivityAttributes.self) { context in
            TodoLockScreenView(state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.88))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "checklist")
                        .foregroundStyle(WidgetTheme.success)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title)
                        .font(.system(.subheadline, weight: .semibold))
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("\(context.state.completedCount)/\(context.state.totalCount) done")
                        .font(.footnote)
                        .foregroundStyle(WidgetTheme.secondaryText)
                }
            } compactLeading: {
                Image(systemName: "checklist")
                    .foregroundStyle(WidgetTheme.success)
            } compactTrailing: {
                Text("\(context.state.completedCount)/\(context.state.totalCount)")
                    .font(.system(.caption2, weight: .bold))
            } minimal: {
                Image(systemName: "checkmark.circle")
                    .foregroundStyle(WidgetTheme.success)
            }
        }
    }
}

private struct TodoLockScreenView: View {
    let state: TodoActivityAttributes.State

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(state.title)
                    .font(.system(.headline, weight: .bold))
                    .foregroundStyle(WidgetTheme.primaryText)
                    .lineLimit(1)
                Spacer()
                progressLabel
            }

            switch UserPreferences.lockScreenStyle {
            case .checklist:
                checklistBody
            case .compact:
                compactBody
            case .progress:
                progressBody
            }
        }
        .padding(16)
    }

    private var progressLabel: some View {
        Text("\(state.completedCount)/\(state.totalCount)")
            .font(.system(.caption, weight: .bold))
            .foregroundStyle(WidgetTheme.success)
    }

    private var checklistBody: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(state.items.prefix(4).enumerated()), id: \.offset) { _, item in
                HStack(spacing: 8) {
                    Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 14))
                        .foregroundStyle(item.isDone ? WidgetTheme.success : WidgetTheme.secondaryText)
                    Text(item.text)
                        .font(.footnote)
                        .foregroundStyle(item.isDone ? WidgetTheme.secondaryText : WidgetTheme.primaryText)
                        .strikethrough(item.isDone)
                        .lineLimit(1)
                }
            }
            if state.items.count > 4 {
                Text("+\(state.items.count - 4) more")
                    .font(.caption2)
                    .foregroundStyle(WidgetTheme.secondaryText)
            }
        }
    }

    private var compactBody: some View {
        Text(nextItemText)
            .font(.footnote)
            .foregroundStyle(WidgetTheme.secondaryText)
            .lineLimit(2)
    }

    private var progressBody: some View {
        VStack(alignment: .leading, spacing: 6) {
            ProgressView(value: progress)
                .tint(WidgetTheme.success)
            Text(nextItemText)
                .font(.footnote)
                .foregroundStyle(WidgetTheme.secondaryText)
                .lineLimit(1)
        }
    }

    private var progress: Double {
        guard state.totalCount > 0 else { return 0 }
        return Double(state.completedCount) / Double(state.totalCount)
    }

    private var nextItemText: String {
        state.items.first(where: { !$0.isDone })?.text ?? "All done!"
    }
}

/// Widget-side read of lock screen style preference from the App Group.
private enum UserPreferences {
    static var lockScreenStyle: LockScreenTodoStyle {
        guard let raw = AppGroup.sharedDefaults.string(forKey: "WakiLockScreenStyle"),
              let style = LockScreenTodoStyle(rawValue: raw) else { return .checklist }
        return style
    }
}

private enum LockScreenTodoStyle: String {
    case checklist, compact, progress
}
