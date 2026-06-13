import SwiftUI

struct MainTabView: View {
    @State private var tab: AppTab = .notes

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.Palette.background.ignoresSafeArea()

            Group {
                switch tab {
                case .notes: FeedView()
                case .settings: PreferencesView()
                }
            }
            .padding(.bottom, 72)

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
