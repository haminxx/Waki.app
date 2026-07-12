import SwiftUI
import Observation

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

    private init() {}

    /// Camera Control / intent: jump to Camera and begin recording immediately.
    func openCameraAndStartRecording() {
        tab = .camera
        autoStartRecording = true
    }

    func consumeAutoStartRecording() -> Bool {
        guard autoStartRecording else { return false }
        autoStartRecording = false
        return true
    }

    func openNote(id: UUID) {
        focusNoteID = id
        tab = .notes
    }

    /// Drain App Group flags written by intents / Locked Capture extension.
    func drainPendingLaunches() {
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
