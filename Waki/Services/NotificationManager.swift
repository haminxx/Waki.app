import Foundation
import UserNotifications

/// Local notifications for reminders and rich media previews after camera capture.
/// Remote rich push is handled by `WakiNotificationService` when a server sends
/// `mutable-content: 1` payloads.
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
    func scheduleReminder(title: String, transcript: String) async {
        let body = transcript.isEmpty ? title : transcript
        let fireDate = Self.extractDate(from: transcript) ?? Date.now.addingTimeInterval(3600)

        let content = UNMutableNotificationContent()
        content.title = title.isEmpty ? "Waki Reminder" : title
        content.body = String(body.prefix(200))
        content.sound = .default
        content.categoryIdentifier = "waki.reminder"

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: "waki-reminder-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )

        do {
            try await UNUserNotificationCenter.current().add(request)
        } catch {
            print("[Notifications] Failed to schedule reminder: \(error)")
        }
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

    private static func extractDate(from text: String) -> Date? {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return detector?.firstMatch(in: text, options: [], range: range)?.date
    }

    private static func makeAttachment(from url: URL) -> UNNotificationAttachment? {
        let ext = url.pathExtension.lowercased()
        let type: String
        switch ext {
        case "jpg", "jpeg", "png", "heic": type = ext
        case "mp4", "mov": type = ext
        case "gif": type = "gif"
        default: type = "jpg"
        }

        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("waki-notif-\(UUID().uuidString).\(type)")
        do {
            try FileManager.default.copyItem(at: url, to: tmp)
            return try UNNotificationAttachment(
                identifier: "media",
                url: tmp,
                options: type == "gif" ? [UNNotificationAttachmentOptionsTypeHintKey: "public.gif"] : nil
            )
        } catch {
            print("[Notifications] Attachment failed: \(error)")
            return nil
        }
    }
}
