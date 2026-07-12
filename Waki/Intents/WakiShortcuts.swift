import AppIntents

/// Exposes Waki's intents to Shortcuts / the Action Button.
/// Assign **"Hold to Record with Waki"** to the Action Button:
/// press to start, press again to stop / save / summarize.
struct WakiShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ToggleRecordingIntent(),
            phrases: [
                "Start recording in \(.applicationName)",
                "Hold to record with \(.applicationName)",
                "Capture a note with \(.applicationName)",
                "\(.applicationName) voice memo",
                "Stop recording in \(.applicationName)"
            ],
            shortTitle: "Hold to Record with Waki",
            systemImageName: "mic.fill"
        )
    }
}
