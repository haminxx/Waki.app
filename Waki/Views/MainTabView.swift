import SwiftUI

struct MainTabView: View {
    @State private var navigation = AppNavigation.shared

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.Palette.background.ignoresSafeArea()

            Group {
                switch navigation.tab {
                case .notes:
                    FeedView(selectedTab: $navigation.tab, focusNoteID: $navigation.focusNoteID)
                case .camera:
                    CameraView(
                        embedded: true,
                        shouldAutoStart: $navigation.autoStartRecording
                    )
                case .settings:
                    PreferencesView()
                }
            }
            .padding(.bottom, navigation.tab == .camera ? 0 : 72)

            LiquidGlassTabBar(selection: $navigation.tab)
        }
        .preferredColorScheme(.dark)
        // Camera Control while the app is open: jump to Camera and start recording.
        .onCameraCaptureEvent { event in
            guard event.phase == .ended else { return }
            if navigation.tab != .camera {
                navigation.openCameraAndStartRecording()
            }
        }
        .onAppear { navigation.drainPendingLaunches() }
    }
}

#Preview {
    MainTabView()
        .environment(CaptureCoordinator.shared)
        .modelContainer(WakiModelContainer.preview())
}
