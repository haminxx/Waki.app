import SwiftUI

/// Root container with three-tab navigation (Notes, Camera, Settings).
struct RootView: View {
    var body: some View {
        MainTabView()
    }
}

#Preview {
    RootView()
        .environment(CaptureCoordinator.shared)
        .modelContainer(WakiModelContainer.preview())
}
