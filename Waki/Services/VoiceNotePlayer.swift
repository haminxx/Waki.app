import Foundation
import AVFoundation
import SwiftData

/// Plays saved voice memos triggered from the Dynamic Island ▶ control.
@MainActor
@Observable
final class VoiceNotePlayer: NSObject, AVAudioPlayerDelegate {
    static let shared = VoiceNotePlayer()

    private(set) var playingNoteID: UUID?
    private(set) var isPlaying = false
    private var player: AVAudioPlayer?

    private override init() {
        super.init()
    }

    func play(noteID: UUID, mediaPath: String) {
        let url = AppGroup.mediaURL(for: mediaPath)
        play(noteID: noteID, url: url)
    }

    func play(noteID: UUID, url: URL) {
        stop()
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)

            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            player.prepareToPlay()
            player.play()
            self.player = player
            self.playingNoteID = noteID
            self.isPlaying = true
        } catch {
            print("[VoiceNotePlayer] Play failed: \(error)")
            playingNoteID = nil
            isPlaying = false
        }
    }

    /// Resolves a note from SwiftData and plays its audio if present.
    func playNote(id: UUID, context: ModelContext) {
        let descriptor = FetchDescriptor<MemoNote>(
            predicate: #Predicate { $0.id == id }
        )
        guard let note = try? context.fetch(descriptor).first,
              note.hasAudio,
              let path = note.mediaPath else {
            print("[VoiceNotePlayer] No audio for note \(id)")
            return
        }
        play(noteID: id, mediaPath: path)
    }

    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
        playingNoteID = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            self.isPlaying = false
            self.playingNoteID = nil
            self.player = nil
        }
    }
}
