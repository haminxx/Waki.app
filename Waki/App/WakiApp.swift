import SwiftUI
import SwiftData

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
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(CaptureCoordinator.shared)
                .task {
                    CaptureCoordinator.shared.configure(modelContext: modelContainer.mainContext)
                    WakiModelContainer.seedSampleDataIfNeeded(modelContainer.mainContext)
                    NotificationManager.shared.configure()
                    _ = await NotificationManager.shared.requestAuthorization()
                    _ = await CaptureAuthorization.requestAll()
                    await importer.observe()
                }
        }
        .modelContainer(modelContainer)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                CaptureCommandBridge.shared.drainPendingCommand()
            }
        }
    }
}
