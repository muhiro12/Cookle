import MHPlatform
import SwiftUI

struct AnnouncementNotificationToggle: View {
    @Environment(NotificationService.self)
    private var notifications
    @AppStorage(\.announcementNotifications)
    private var isEnabled

    var body: some View {
        Toggle(
            "Notify About Announcements",
            isOn: notifications.isAuthorizationGranted ? $isEnabled : .constant(false)
        )
        .disabled(!notifications.isAuthorizationGranted)
    }
}
