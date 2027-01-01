#if os(macOS)
import AppKit

@MainActor
final class CookleNotificationAppDelegate: NSObject, NSApplicationDelegate {
    weak var notificationService: NotificationService?
}
#endif
