import AppIntents

/// Exposes Waki's intents to Shortcuts / the Action Button. Assign the
/// "Start Waki Recording" shortcut to the Action Button in Settings to get
/// Dynamic Island STT capture with Reminder / Task / Request actions.
struct WakiShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ToggleRecordingIntent(),
            phrases: [
                "Start recording in \(.applicationName)",
                "Capture a note with \(.applicationName)",
                "\(.applicationName) voice memo"
            ],
            shortTitle: "Start Waki Recording",
            systemImageName: "mic.fill"
        )
    }
}
