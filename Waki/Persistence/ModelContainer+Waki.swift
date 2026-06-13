import Foundation
import SwiftData

/// Builds the SwiftData `ModelContainer`. The store lives inside the App Group
/// container so background intents and extensions read/write the same data as
/// the main app.
enum WakiModelContainer {
    static let shared: ModelContainer = make()

    private static func make() -> ModelContainer {
        let schema = Schema([MemoNote.self])

        let groupConfiguration = ModelConfiguration(
            schema: schema,
            groupContainer: .identifier(AppGroup.identifier)
        )

        do {
            return try ModelContainer(for: schema, configurations: [groupConfiguration])
        } catch {
            // The App Group may be unavailable if signing isn't configured yet.
            // Fall back to a default local store so the app still launches.
            assertionFailure("Falling back to local store; App Group unavailable: \(error)")
            do {
                return try ModelContainer(for: schema)
            } catch {
                fatalError("Unable to create SwiftData ModelContainer: \(error)")
            }
        }
    }

    /// In-memory container seeded with sample notes, for SwiftUI previews.
    @MainActor
    static func preview() -> ModelContainer {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        do {
            let container = try ModelContainer(for: MemoNote.self, configurations: configuration)
            for note in MemoNote.sampleNotes {
                container.mainContext.insert(note)
            }
            return container
        } catch {
            fatalError("Unable to create preview ModelContainer: \(error)")
        }
    }

    /// Seeds sample notes once on first launch in DEBUG so the feed isn't empty
    /// before any real captures exist. No-op in release builds.
    @MainActor
    static func seedSampleDataIfNeeded(_ context: ModelContext) {
        #if DEBUG
        let seededKey = "WakiDidSeedSampleData"
        guard !UserDefaults.standard.bool(forKey: seededKey) else { return }
        defer { UserDefaults.standard.set(true, forKey: seededKey) }

        let existing = (try? context.fetchCount(FetchDescriptor<MemoNote>())) ?? 0
        guard existing == 0 else { return }

        for note in MemoNote.sampleNotes {
            context.insert(note)
        }
        try? context.save()
        #endif
    }
}
