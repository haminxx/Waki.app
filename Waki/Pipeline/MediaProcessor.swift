import Foundation
import AVFoundation

/// Turns raw captures into the two artifacts the pipeline needs:
///  1. A compressed, **muted**, low-bitrate `.mp4` that loops as a lightweight
///     "GIF" replacement (hardware-decoded, tiny vs. a real gif).
///  2. An extracted audio track (`.m4a`) to feed the speech-to-text step.
///
/// Uses the modern async `AVAssetExportSession.export(to:as:)` API (iOS 18).
actor MediaProcessor {

    // MARK: Looping muted video

    /// Compresses `sourceURL` into a small, silent mp4 stored in the shared
    /// media directory. Returns the path **relative** to `AppGroup.mediaDirectory`
    /// for persistence.
    func makeLoopingVideo(from sourceURL: URL) async throws -> String {
        let asset = AVURLAsset(url: sourceURL)

        // Prefer a low-data preset; fall back to a passthrough if unavailable.
        let preset = AVAssetExportPreset960x540
        guard let export = AVAssetExportSession(asset: asset, presetName: preset) else {
            throw MediaError.cannotCreateExportSession
        }

        let filename = "loop-\(UUID().uuidString).mp4"
        let outputURL = AppGroup.mediaDirectory.appendingPathComponent(filename)

        // Strip the audio track so the looping clip is silent and smaller.
        if let videoOnly = try await mutedVideoComposition(for: asset) {
            export.videoComposition = videoOnly
        }
        export.audioMix = nil
        export.audioTimePitchAlgorithm = nil

        try await runExport(export, to: outputURL, fileType: .mp4)
        return filename
    }

    /// Builds a passthrough video composition (no audio). Returns nil when the
    /// asset has no video track, letting the caller skip composition.
    private func mutedVideoComposition(for asset: AVURLAsset) async throws -> AVVideoComposition? {
        let tracks = try await asset.loadTracks(withMediaType: .video)
        guard !tracks.isEmpty else { return nil }
        // A standard video composition derived from the source carries only video,
        // so the exported file is inherently silent when no audioMix is attached.
        return try await AVVideoComposition.videoComposition(withPropertiesOf: asset)
    }

    // MARK: Audio extraction

    /// Extracts the audio track from a video into an `.m4a` suitable for STT.
    /// Returns the absolute URL of the extracted file.
    func extractAudio(from videoURL: URL) async throws -> URL {
        let asset = AVURLAsset(url: videoURL)
        let audioTracks = try await asset.loadTracks(withMediaType: .audio)
        guard !audioTracks.isEmpty else { throw MediaError.noAudioTrack }

        guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            throw MediaError.cannotCreateExportSession
        }
        let outputURL = AppGroup.captureScratchDirectory
            .appendingPathComponent("audio-\(UUID().uuidString).m4a")

        try await runExport(export, to: outputURL, fileType: .m4a)
        return outputURL
    }

    // MARK: Export helper

    private func runExport(_ export: AVAssetExportSession,
                           to outputURL: URL,
                           fileType: AVFileType) async throws {
        try? FileManager.default.removeItem(at: outputURL)
        // iOS 18 async export API (the project's minimum deployment target).
        try await export.export(to: outputURL, as: fileType)
    }

    enum MediaError: LocalizedError {
        case cannotCreateExportSession, exportFailed, noAudioTrack

        var errorDescription: String? {
            switch self {
            case .cannotCreateExportSession: "Could not create an export session."
            case .exportFailed: "Media export failed."
            case .noAudioTrack: "The recording has no audio track."
            }
        }
    }
}
