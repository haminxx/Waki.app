import SwiftUI

struct MainTabView: View {
    @State private var tab: AppTab = .notes

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.Palette.background.ignoresSafeArea()

            Group {
                switch tab {
                case .notes:
                    FeedView(selectedTab: $tab)
                case .camera:
                    CameraView(embedded: true)
                case .settings:
                    PreferencesView()
                }
            }
            // Camera is full-bleed under the tab bar; other tabs keep content clear.
            .padding(.bottom, tab == .camera ? 0 : 72)

            LiquidGlassTabBar(selection: $tab)
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    MainTabView()
        .environment(CaptureCoordinator.shared)
        .modelContainer(WakiModelContainer.preview())
}
