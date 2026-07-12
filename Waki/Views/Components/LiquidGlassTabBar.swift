import SwiftUI

enum AppTab: Hashable, CaseIterable {
    case notes, camera, settings

    var icon: String {
        switch self {
        case .notes: "note.text.badge.plus"
        case .camera: "camera.fill"
        case .settings: "slider.horizontal.3"
        }
    }

    var label: String {
        switch self {
        case .notes: "Notes"
        case .camera: "Camera"
        case .settings: "Settings"
        }
    }
}

/// Glass pill tab bar with Notes / Camera / Settings. Camera is the center tab
/// so the Action Button camera path and in-app shutter land on the same screen.
struct LiquidGlassTabBar: View {
    @Binding var selection: AppTab
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                tabButton(tab)
            }
        }
        .padding(6)
        .background {
            RoundedRectangle(cornerRadius: Theme.Layout.tabBarRadius, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Layout.tabBarRadius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.1), lineWidth: 0.5)
                )
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 8)
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let selected = selection == tab
        let isCamera = tab == .camera
        return Button {
            withAnimation(.spring(duration: 0.35, bounce: 0.18)) { selection = tab }
        } label: {
            ZStack {
                if selected {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Theme.Palette.tabSelection)
                        .matchedGeometryEffect(id: "tab", in: ns)
                        .frame(width: isCamera ? 64 : 56, height: 44)
                }
                Image(systemName: tab.icon)
                    .font(.system(size: isCamera ? 22 : 20, weight: .medium))
                    .foregroundStyle(selected ? Theme.Palette.liveGreen : Theme.Palette.secondaryText)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.label)
    }
}
