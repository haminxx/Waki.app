import Foundation
import AVFoundation
import LockedCameraCapture

/// Receives video files captured by the Locked Camera Capture extension and
/// routes them into the normal processing pipeline.
///
/// When the extension records into its session content directory and opens the
/// app, iOS surfaces those files through
/// `LockedCameraCaptureManager.shared.sessionContentUpdates`.
@MainActor
final class LockedCaptureImporter {
    private let coordinator: CaptureCoordinator

    init(coordinator: CaptureCoordinator = .shared) {
        self.coordinator = coordinator
    }

    /// Long-lived task: awaits forwarded captures for the app's lifetime.
    func observe() async {
        for await update in LockedCameraCaptureManager.shared.sessionContentUpdates {
            switch update {
            case .initial(let urls):
                for url in urls { await importClip(at: url) }
            case .added(let url):
                await importClip(at: url)
            case .removed:
                break
            @unknown default:
                break
            }
        }
    }

    private func importClip(at url: URL) async {
        // Move the forwarded file into our shared media scratch so it survives
        // the extension's container being cleared, then hand it to the pipeline.
        let destination = AppGroup.captureScratchDirectory
            .appendingPathComponent("imported-\(url.lastPathComponent)")
        do {
            try? FileManager.default.removeItem(at: destination)
            try FileManager.default.copyItem(at: url, to: destination)
            let duration = await Self.duration(of: destination)
            coordinator.handleCapturedVideo(at: destination, duration: duration)
        } catch {
            print("[LockedImport] Failed to import \(url.lastPathComponent): \(error)")
        }
    }

    private static func duration(of url: URL) async -> TimeInterval {
        let asset = AVURLAsset(url: url)
        let seconds = (try? await asset.load(.duration).seconds) ?? 0
        return seconds.isFinite ? seconds : 0
    }
}
