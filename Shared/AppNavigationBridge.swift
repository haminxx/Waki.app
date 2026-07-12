import Foundation

/// Cross-process launch flags for Camera Control / Locked Capture → main app.
/// Written from intents & the capture extension; drained by the running app.
enum AppNavigationBridge {
    private static let cameraRecordKey = "WakiPendingCameraAndRecord"
    private static let noteIDKey = "WakiPendingNoteID"
    private static let tabKey = "WakiPendingTab"
    private static let notesCacheKey = "WakiIslandNotesCache"

    enum TabDestination: String {
        case notes
        case camera
        case settings
    }

    /// Request that the main app open the Camera tab and begin recording.
    static func requestCameraAndRecord() {
        AppGroup.sharedDefaults.set(true, forKey: cameraRecordKey)
        AppGroup.sharedDefaults.set(TabDestination.camera.rawValue, forKey: tabKey)
    }

    /// Returns `true` once if a Camera Control / intent asked to start recording.
    static func consumeCameraAndRecord() -> Bool {
        let pending = AppGroup.sharedDefaults.bool(forKey: cameraRecordKey)
        if pending {
            AppGroup.sharedDefaults.set(false, forKey: cameraRecordKey)
        }
        return pending
    }

    static var hasPendingCameraAndRecord: Bool {
        AppGroup.sharedDefaults.bool(forKey: cameraRecordKey)
    }

    static func requestTab(_ tab: TabDestination) {
        AppGroup.sharedDefaults.set(tab.rawValue, forKey: tabKey)
    }

    static func consumeTab() -> TabDestination? {
        guard let raw = AppGroup.sharedDefaults.string(forKey: tabKey),
              let tab = TabDestination(rawValue: raw) else { return nil }
        AppGroup.sharedDefaults.removeObject(forKey: tabKey)
        return tab
    }

    /// Deep-link to a specific note from the Dynamic Island list.
    static func requestOpenNote(id: UUID) {
        AppGroup.sharedDefaults.set(id.uuidString, forKey: noteIDKey)
        AppGroup.sharedDefaults.set(TabDestination.notes.rawValue, forKey: tabKey)
    }

    static func consumeOpenNoteID() -> UUID? {
        guard let raw = AppGroup.sharedDefaults.string(forKey: noteIDKey),
              let id = UUID(uuidString: raw) else { return nil }
        AppGroup.sharedDefaults.removeObject(forKey: noteIDKey)
        return id
    }

    // MARK: Voice playback from Island ▶

    private static let playNoteKey = "WakiPendingPlayNoteID"

    static func requestPlayNote(id: UUID) {
        AppGroup.sharedDefaults.set(id.uuidString, forKey: playNoteKey)
    }

    static func consumePlayNoteID() -> UUID? {
        guard let raw = AppGroup.sharedDefaults.string(forKey: playNoteKey),
              let id = UUID(uuidString: raw) else { return nil }
        AppGroup.sharedDefaults.removeObject(forKey: playNoteKey)
        return id
    }

    // MARK: Notes cache for Dynamic Island (widget process can't query SwiftData)

    static func saveIslandNotes(_ notes: [IslandNotePreview]) {
        guard let data = try? JSONEncoder().encode(notes) else { return }
        AppGroup.sharedDefaults.set(data, forKey: notesCacheKey)
    }

    static func loadIslandNotes() -> [IslandNotePreview] {
        guard let data = AppGroup.sharedDefaults.data(forKey: notesCacheKey),
              let notes = try? JSONDecoder().decode([IslandNotePreview].self, from: data) else {
            return []
        }
        return notes
    }
}

/// Compact note row shown when the Dynamic Island is expanded / long-pressed.
struct IslandNotePreview: Codable, Hashable, Identifiable, Sendable {
    var id: UUID
    var title: String
    var detail: String
    var hasVideo: Bool
    var hasAudio: Bool
    /// Relative path under App Group media dir, for Island ▶ playback.
    var mediaPath: String?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        detail: String = "",
        hasVideo: Bool = false,
        hasAudio: Bool = false,
        mediaPath: String? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.hasVideo = hasVideo
        self.hasAudio = hasAudio
        self.mediaPath = mediaPath
        self.createdAt = createdAt
    }

    /// Short summarized line for the Island list.
    var listLine: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            if hasVideo { return "Video note" }
            if hasAudio { return "Voice note" }
            return "Note"
        }
        return String(trimmed.prefix(52))
    }

    var canPlayAudio: Bool { hasAudio && mediaPath != nil }
}
