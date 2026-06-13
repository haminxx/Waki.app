import UserNotifications

/// Handles rich push notification media attachments when the server sends
/// `mutable-content: 1`. Local notifications with attachments do not need this
/// extension; it is required for remote APNs payloads per Apple's documentation.
class NotificationService: UNNotificationServiceExtension {
    private var contentHandler: ((UNNotificationContent) -> Void)?
    private var bestAttemptContent: UNMutableNotificationContent?

    override func didReceive(
        _ request: UNNotificationRequest,
        withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
    ) {
        self.contentHandler = contentHandler
        bestAttemptContent = (request.content.mutableCopy() as? UNMutableNotificationContent)

        guard let content = bestAttemptContent else {
            contentHandler(request.content)
            return
        }

        let userInfo = content.userInfo
        let attachmentURLString = (userInfo["attachment-url"] as? String)
            ?? (userInfo["media-url"] as? String)
            ?? ((userInfo["data"] as? [String: Any])?["attachment-url"] as? String)

        guard let attachmentURLString,
              let attachmentURL = URL(string: attachmentURLString) else {
            contentHandler(content)
            return
        }

        downloadAttachment(from: attachmentURL) { attachment in
            if let attachment {
                content.attachments = [attachment]
            }
            contentHandler(content)
        }
    }

    override func serviceExtensionTimeWillExpire() {
        if let contentHandler, let bestAttemptContent {
            contentHandler(bestAttemptContent)
        }
    }

    private func downloadAttachment(from url: URL, completion: @escaping (UNNotificationAttachment?) -> Void) {
        let task = URLSession.shared.downloadTask(with: url) { localURL, response, error in
            guard error == nil, let localURL else {
                completion(nil)
                return
            }

            let ext = url.pathExtension.isEmpty ? "jpg" : url.pathExtension
            let tmp = FileManager.default.temporaryDirectory
                .appendingPathComponent("waki-rich-\(UUID().uuidString).\(ext)")

            do {
                try FileManager.default.moveItem(at: localURL, to: tmp)
                let attachment = try UNNotificationAttachment(identifier: "media", url: tmp, options: nil)
                completion(attachment)
            } catch {
                completion(nil)
            }
        }
        task.resume()
    }
}
