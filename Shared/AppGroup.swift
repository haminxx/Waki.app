import Foundation

/// Central definition of the shared App Group used by the main app and its
/// extensions (widget / live activity, locked camera capture). The SwiftData
/// store, captured media, and the cross-process command bridge all live inside
/// this container so every process sees the same data.
///
/// Lives in `Shared/` because both the app and the widget extension reference it.
enum AppGroup {
    /// Keep this in sync with the three `.entitlements` files and `project.yml`.
    static let identifier = "group.com.waki.Waki"

    /// Root of the shared container. Falls back to the local Documents
    /// directory when the App Group is unavailable (e.g. a misconfigured
    /// provisioning profile), so the app still runs in a degraded mode.
    static var containerURL: URL {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
            ?? URL.documentsDirectory
    }

    /// Directory where compressed looping videos and audio memos are stored.
    static var mediaDirectory: URL {
        ensureDirectory(containerURL.appendingPathComponent("Media", isDirectory: true))
    }

    /// Scratch directory for in-progress recordings before they are processed.
    static var captureScratchDirectory: URL {
        ensureDirectory(containerURL.appendingPathComponent("Scratch", isDirectory: true))
    }

    /// UserDefaults shared across the app group (used by the capture command bridge).
    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }

    /// Resolves a stored relative media path back to an absolute URL.
    static func mediaURL(for relativePath: String) -> URL {
        mediaDirectory.appendingPathComponent(relativePath)
    }

    @discardableResult
    private static func ensureDirectory(_ url: URL) -> URL {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
