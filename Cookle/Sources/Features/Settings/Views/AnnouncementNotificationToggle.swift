import MHPlatform
import SwiftUI

struct AnnouncementNotificationToggle: View {
    @Environment(NotificationService.self)
    private var notifications
    @AppStorage(\.announcementNotifications)
    private var isEnabled

    var body: some View {
        Toggle("Notify About Announcements", isOn: $isEnabled)
            .onChange(of: isEnabled) {
                if isEnabled {
                    Task { await notifications.requestSettingsAuthorizationIfNeeded() }
                }
            }
    }
}
