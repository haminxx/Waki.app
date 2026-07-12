import Foundation
import UserNotifications
import UniformTypeIdentifiers

/// Local notifications for timed reminders and rich media previews after capture.
/// When speech mentions a time, schedules a calendar-triggered alert with the
/// looping video (or poster) attached so the notification surfaces the clip.
/// Remote rich push is handled by `WakiNotificationService` for `mutable-content` payloads.
@MainActor
final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()

    private override init() {
        super.init()
    }

    func configure() {
        UNUserNotificationCenter.current().delegate = self
    }

    /// Requests alert, badge, sound, and time-sensitive delivery.
    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .badge, .sound, .timeSensitive]
            )
        } catch {
            print("[Notifications] Authorization failed: \(error)")
            return false
        }
    }

    // MARK: Reminders

    /// Schedules a reminder from voice input. Uses NSDataDetector to find a
    /// date/time in the transcript; falls back to one hour from now.
    func scheduleReminder(title: String, transcript: String, mediaURL: URL? = nil) async {
        let body = transcript.isEmpty ? title : transcript
        let fireDate = Self.extractDate(from: transcript) ?? Date.now.addingTimeInterval(3600)
        await scheduleTimedRichNotification(
            title: title.isEmpty ? "Waki Reminder" : title,
            body: String(body.prefix(200)),
            fireDate: fireDate,
            mediaURL: mediaURL,
            category: "waki.reminder"
        )
    }

    // MARK: Rich media (camera captures)

    /// Delivers a local notification with an image, video, or looping GIF attachment.
    func scheduleRichMediaNotification(
        title: String,
        body: String,
        mediaURL: URL?,
        delay: TimeInterval = 2
    ) async {
        guard UserPreferences.richNotificationsEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = "waki.media"

        if let mediaURL, let attachment = Self.makeAttachment(from: mediaURL) {
            content.attachments = [attachment]
        }

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(delay, 1), repeats: false)
        let request = UNNotificationRequest(
            identifier: "waki-media-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        do {
            try await UNUserNotificationCenter.current().add(request)
        } catch {
            print("[Notifications] Failed to schedule rich notification: \(error)")
        }
    }

    /// When speech mentions a clock time / date, fire a rich notification at that
    /// moment with the looping video attached (expanded notification plays the clip).
    func scheduleTimedRichNotificationIfNeeded(
        title: String,
        body: String,
        transcript: String,
        mediaURL: URL?
    ) async {
        guard UserPreferences.richNotificationsEnabled else { return }
        guard let fireDate = Self.extractDate(from: transcript) else { return }
        // Ignore dates that already passed by more than a minute (detector noise).
        guard fireDate.timeIntervalSinceNow > 60 else { return }

        await scheduleTimedRichNotification(
            title: title,
            body: body,
            fireDate: fireDate,
            mediaURL: mediaURL,
            category: "waki.timed-media"
        )
    }

    private func scheduleTimedRichNotification(
        title: String,
        body: String,
        fireDate: Date,
        mediaURL: URL?,
        category: String
    ) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = category
        content.interruptionLevel = .timeSensitive

        if let mediaURL, let attachment = Self.makeAttachment(from: mediaURL) {
            content.attachments = [attachment]
        }

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: "waki-timed-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        do {
            try await UNUserNotificationCenter.current().add(request)
            print("[Notifications] Timed rich alert at \(fireDate)")
        } catch {
            print("[Notifications] Failed to schedule timed notification: \(error)")
        }
    }

    /// Share request placeholder — notifies the user that a plan was queued.
    func scheduleRequestNotification(title: String, transcript: String) async {
        let content = UNMutableNotificationContent()
        content.title = title.isEmpty ? "Hangout Request" : title
        content.body = transcript.isEmpty
            ? "Your plan is ready to share once friends are connected."
            : String(transcript.prefix(200))
        content.sound = .default
        content.categoryIdentifier = "waki.request"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "waki-request-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        do {
            try await UNUserNotificationCenter.current().add(request)
        } catch {
            print("[Notifications] Failed to schedule request: \(error)")
        }
    }

    // MARK: UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    // MARK: Helpers

    /// Public so the pipeline / coordinator can detect mentioned times.
    static func extractDate(from text: String) -> Date? {
        let combined = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !combined.isEmpty else { return nil }
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        let range = NSRange(combined.startIndex..<combined.endIndex, in: combined)
        guard let match = detector?.firstMatch(in: combined, options: [], range: range),
              let date = match.date else { return nil }
        return date
    }

    /// True when the transcript/summary contains a parseable future date/time.
    static func mentionsFutureTime(in text: String) -> Bool {
        guard let date = extractDate(from: text) else { return false }
        return date.timeIntervalSinceNow > 60
    }

    private static func makeAttachment(from url: URL) -> UNNotificationAttachment? {
        let ext = url.pathExtension.lowercased()
        let typeHint: String?
        switch ext {
        case "jpg", "jpeg": typeHint = UTType.jpeg.identifier
        case "png": typeHint = UTType.png.identifier
        case "heic": typeHint = "public.heic"
        case "mp4": typeHint = UTType.mpeg4Movie.identifier
        case "mov": typeHint = UTType.quickTimeMovie.identifier
        case "gif": typeHint = UTType.gif.identifier
        case "m4a": typeHint = nil // audio-only not useful as rich image
        default: typeHint = nil
        }

        // Skip non-visual attachments for rich notifications.
        if ["m4a", "caf", "wav", "mp3"].contains(ext) { return nil }

        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("waki-notif-\(UUID().uuidString).\(ext.isEmpty ? "mp4" : ext)")
        do {
            try? FileManager.default.removeItem(at: tmp)
            try FileManager.default.copyItem(at: url, to: tmp)
            var options: [AnyHashable: Any]?
            if let typeHint {
                options = [UNNotificationAttachmentOptionsTypeHintKey: typeHint]
            }
            // Prefer thumbnail framing for video so the banner shows an image
            // and the expanded view can play the looping clip.
            if ["mp4", "mov"].contains(ext) {
                options = (options ?? [:]).merging([
                    UNNotificationAttachmentOptionsThumbnailHiddenKey: false
                ]) { _, new in new }
            }
            return try UNNotificationAttachment(
                identifier: "media",
                url: tmp,
                options: options
            )
        } catch {
            print("[Notifications] Attachment failed: \(error)")
            return nil
        }
    }
}
