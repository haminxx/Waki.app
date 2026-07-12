import SwiftUI
import SwiftData
import LockedCameraCapture

@main
struct WakiApp: App {
    /// Shared SwiftData container, backed by the App Group so intents and
    /// extensions read/write the same store.
    let modelContainer = WakiModelContainer.shared

    @State private var importer = LockedCaptureImporter()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // Touch the coordinator early so it registers the intent bridge handler
        // as soon as the process launches (important for background intents).
        _ = CaptureCoordinator.shared
        _ = AppNavigation.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(CaptureCoordinator.shared)
                .overlay(alignment: .top) {
                    if let banner = AppNavigation.shared.playbackBanner {
                        Text(banner)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(.ultraThinMaterial, in: Capsule())
                            .padding(.top, 56)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
                .animation(.spring(duration: 0.35), value: AppNavigation.shared.playbackBanner)
                .task {
                    CaptureCoordinator.shared.configure(modelContext: modelContainer.mainContext)
                    WakiModelContainer.seedSampleDataIfNeeded(modelContainer.mainContext)
                    CaptureCoordinator.shared.refreshIslandNotes()
                    NotificationManager.shared.configure()
                    _ = await NotificationManager.shared.requestAuthorization()
                    _ = await CaptureAuthorization.requestAll()
                    AppNavigation.shared.drainPendingLaunches(modelContext: modelContainer.mainContext)
                    await importer.observe()
                }
                .onOpenURL { url in
                    handleOpenURL(url)
                }
                .onContinueUserActivity(NSUserActivityTypeLockedCameraCapture) { _ in
                    AppNavigation.shared.openCameraAndStartRecording()
                }
        }
        .modelContainer(modelContainer)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                CaptureCommandBridge.shared.drainPendingCommand()
                AppNavigation.shared.drainPendingLaunches(modelContext: modelContainer.mainContext)
            }
        }
    }

    private func handleOpenURL(_ url: URL) {
        guard url.scheme == "waki" else { return }
        switch url.host {
        case "camera":
            AppNavigation.shared.openCameraAndStartRecording()
        case "notes":
            AppNavigation.shared.tab = .notes
        default:
            AppNavigation.shared.tab = .notes
        }
    }
}
