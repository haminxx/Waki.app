import AppIntents

/// Plays a saved voice memo from the Dynamic Island ▶ button.
struct PlayVoiceNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Play Waki Voice Note"
    static var description = IntentDescription("Plays the audio for a summarized voice note.")
    /// Bring the app forward enough to own the audio session and play the memo.
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Note ID")
    var noteID: String

    init() {
        self.noteID = ""
    }

    init(noteID: UUID) {
        self.noteID = noteID.uuidString
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: noteID) {
            AppNavigationBridge.requestPlayNote(id: id)
        }
        return .result()
    }
}

/// Opens the main app to a specific note from the Dynamic Island notes list.
struct OpenIslandNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Waki Note"
    static var description = IntentDescription("Opens a captured note from the Dynamic Island.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Note ID")
    var noteID: String

    init() {
        self.noteID = ""
    }

    init(noteID: UUID) {
        self.noteID = noteID.uuidString
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: noteID) {
            AppNavigationBridge.requestOpenNote(id: id)
        }
        return .result()
    }
}

/// Opens the Notes tab from the Dynamic Island.
struct OpenNotesTabIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Waki Notes"
    static var description = IntentDescription("Opens the Notes tab in Waki.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        AppNavigationBridge.requestTab(.notes)
        return .result()
    }
}
