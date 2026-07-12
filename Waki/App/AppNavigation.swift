import SwiftUI
import Observation
import SwiftData

/// In-process navigation for Camera Control deep links and Island note opens.
@MainActor
@Observable
final class AppNavigation {
    static let shared = AppNavigation()

    var tab: AppTab = .notes
    /// When true, `CameraView` starts recording as soon as the session is ready.
    var autoStartRecording = false
    /// Optional note to focus after opening the Notes tab from the Island.
    var focusNoteID: UUID?
    /// Banner text while a voice memo from the Island is playing.
    var playbackBanner: String?

    private init() {}

    /// Camera Control / intent: jump to Camera and begin recording immediately.
    func openCameraAndStartRecording() {
        tab = .camera
        autoStartRecording = true
    }

    func openNote(id: UUID) {
        focusNoteID = id
        tab = .notes
    }

    func playVoiceNote(id: UUID, context: ModelContext) {
        tab = .notes
        VoiceNotePlayer.shared.playNote(id: id, context: context)
        playbackBanner = "Playing voice note…"
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            if playbackBanner == "Playing voice note…" {
                playbackBanner = nil
            }
        }
    }

    /// Drain App Group flags written by intents / Locked Capture extension.
    func drainPendingLaunches(modelContext: ModelContext? = nil) {
        if let playID = AppNavigationBridge.consumePlayNoteID() {
            if let modelContext {
                playVoiceNote(id: playID, context: modelContext)
            } else {
                AppNavigationBridge.requestPlayNote(id: playID)
            }
            return
        }
        if AppNavigationBridge.consumeCameraAndRecord() {
            openCameraAndStartRecording()
            return
        }
        if let noteID = AppNavigationBridge.consumeOpenNoteID() {
            openNote(id: noteID)
            return
        }
        if let tab = AppNavigationBridge.consumeTab() {
            switch tab {
            case .notes: self.tab = .notes
            case .camera: self.tab = .camera
            case .settings: self.tab = .settings
            }
        }
    }
}
