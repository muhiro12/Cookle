#if os(iOS)
import UIKit
import UserNotifications

/// Reads the cold scene's notification origin before normal foreground recording.
@MainActor
final class CookleNotificationAppDelegate: NSObject, UIApplicationDelegate {
    private struct PendingOpen {
        let openedAt: Date
        let deliveredAt: Date
        let announcement: UNNotificationResponse?
    }

    weak var notificationService: NotificationService? {
        didSet {
            if let pendingNotification, let notificationService {
                notificationService.recordNotificationOpen(
                    deliveredAt: pendingNotification.deliveredAt,
                    at: pendingNotification.openedAt
                )
                if let response = pendingNotification.announcement {
                    Task {
                        await notificationService.openAnnouncement(response)
                    }
                }
                self.pendingNotification = nil
            }
        }
    }
    private var pendingNotification: PendingOpen?

    func application(
        _: UIApplication,
        configurationForConnecting session: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        if let response = options.notificationResponse, NotificationService.opensApp(response) {
            let openedAt = Date.now
            let announcement = NotificationService.isAnnouncement(response) ? response : nil
            if let notificationService {
                notificationService.recordNotificationOpen(
                    deliveredAt: response.notification.date,
                    at: openedAt
                )
                if let announcement {
                    Task {
                        await notificationService.openAnnouncement(announcement)
                    }
                }
            } else {
                pendingNotification = .init(
                    openedAt: openedAt,
                    deliveredAt: response.notification.date,
                    announcement: announcement
                )
            }
        }
        return .init(name: nil, sessionRole: session.role)
    }
}
#endif
