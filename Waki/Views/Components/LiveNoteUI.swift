import SwiftUI

// MARK: - Live status bar

struct LiveStatusBar: View {
    var isLive: Bool
    var elapsed: TimeInterval = 0
    var onRefresh: () -> Void = {}

    var body: some View {
        HStack(spacing: 10) {
            if isLive {
                HStack(spacing: 6) {
                    Circle().fill(Theme.Palette.liveGreen).frame(width: 7, height: 7)
                    Text("LIVE")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(Theme.Palette.liveGreen)
                }
            }

            Spacer()

            HStack(spacing: 6) {
                Text(formattedElapsed)
                    .font(.system(.caption, design: .monospaced, weight: .semibold))
                    .foregroundStyle(Theme.Palette.secondaryText)
                Image(systemName: "info.circle")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.Palette.tertiaryText)
            }

            Button(action: onRefresh) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Palette.secondaryText)
            }
            .buttonStyle(.plain)

            Image(systemName: "crown.fill")
                .font(.system(size: 14))
                .foregroundStyle(Theme.Palette.proGold)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .liveCard(radius: Theme.Layout.pillRadius)
    }

    private var formattedElapsed: String {
        let t = max(0, Int(elapsed))
        let h = t / 3600, m = (t % 3600) / 60, s = t % 60
        return h > 0 ? String(format: "%02d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }
}

// MARK: - MEMO / TODO toggle

struct ModeToggle: View {
    @Binding var mode: NoteMode
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(NoteMode.allCases, id: \.self) { item in
                Button {
                    withAnimation(.spring(duration: 0.32, bounce: 0.15)) { mode = item }
                } label: {
                    Text(item.title)
                        .font(.system(size: 13, weight: .bold))
                        .tracking(0.5)
                        .foregroundStyle(mode == item ? Theme.Palette.primaryText : Theme.Palette.tertiaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background {
                            if mode == item {
                                Capsule()
                                    .fill(Theme.Palette.cardElevated)
                                    .matchedGeometryEffect(id: "mode", in: ns)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .liveCard(radius: Theme.Layout.pillRadius)
    }
}

enum NoteMode: String, CaseIterable {
    case memo, todo

    var title: String {
        switch self {
        case .memo: "MEMO"
        case .todo: "TODO"
        }
    }

    var noteKind: NoteKind {
        switch self {
        case .memo: .note
        case .todo: .checklist
        }
    }
}

// MARK: - Action tiles

struct ActionTile: View {
    let title: String
    var subtitle: String? = nil
    let systemImage: String
    var tint: Color = Theme.Palette.liveGreen
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Palette.primaryText)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(Theme.Palette.secondaryText)
                        .padding(.top, 2)
                }
                Spacer(minLength: 8)
                HStack {
                    Spacer()
                    Image(systemName: systemImage)
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(tint.opacity(0.9))
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .liveCard(radius: Theme.Layout.tileRadius)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Settings building blocks

struct SettingsSectionHeader: View {
    let title: String
    var badge: String? = nil
    var badgeColor: Color = Theme.Palette.proGold

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(Theme.Typography.section)
                .foregroundStyle(Theme.Palette.secondaryText)
            if let badge {
                Text(badge)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(badgeColor, in: Capsule())
            }
        }
        .padding(.leading, 4)
    }
}

struct SettingsRow: View {
    let icon: String
    var iconColor: Color = Theme.Palette.liveGreen
    let title: String
    var value: String? = nil
    var showChevron: Bool = true

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(iconColor)
                .frame(width: 30, height: 30)
                .overlay {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
            Text(title)
                .font(.body)
                .foregroundStyle(Theme.Palette.primaryText)
            Spacer()
            if let value {
                Text(value)
                    .font(.body)
                    .foregroundStyle(Theme.Palette.secondaryText)
            }
            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.Palette.tertiaryText)
            }
        }
        .padding(.vertical, 4)
    }
}

struct SettingsToggleRow: View {
    let icon: String
    var iconColor: Color = Theme.Palette.liveGreen
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(iconColor)
                .frame(width: 30, height: 30)
                .overlay {
                    Image(systemName: icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
            Text(title)
                .font(.body)
                .foregroundStyle(Theme.Palette.primaryText)
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden().tint(Theme.Palette.liveGreen)
        }
        .padding(.vertical, 4)
    }
}

struct SettingsGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .liveCard(radius: Theme.Layout.tileRadius)
    }
}

struct SettingsInsetDivider: View {
    var body: some View {
        Divider().overlay(Theme.Palette.stroke).padding(.leading, 44).padding(.vertical, 6)
    }
}

struct PremiumBanner: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "crown.fill")
                .font(.title2)
                .foregroundStyle(Theme.Palette.proGold)
            VStack(alignment: .leading, spacing: 2) {
                Text("WAKI +")
                    .font(.system(.headline, weight: .bold))
                    .foregroundStyle(Theme.Palette.primaryText)
                Text("Experience all the features.")
                    .font(.caption)
                    .foregroundStyle(Theme.Palette.secondaryText)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(Theme.Palette.tertiaryText)
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: Theme.Layout.tileRadius, style: .continuous)
                .fill(Theme.Palette.card)
                .overlay(alignment: .trailing) {
                    LinearGradient(
                        colors: [Theme.Palette.liveGreen.opacity(0.35), .clear],
                        startPoint: .trailing,
                        endPoint: .leading
                    )
                    .frame(width: 120)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Layout.tileRadius, style: .continuous))
                }
        }
    }
}

struct LayoutPreviewTile: View {
    let title: String
    let systemImage: String
    var locked: Bool = false

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.Palette.cardElevated)
                    .frame(height: 56)
                Image(systemName: systemImage)
                    .font(.system(size: 22))
                    .foregroundStyle(Theme.Palette.secondaryText)
                if locked {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.black.opacity(0.55))
                    Image(systemName: "lock.fill")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            Text(title)
                .font(.caption2)
                .foregroundStyle(Theme.Palette.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }
}
