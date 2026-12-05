import MHPlatform
import SwiftUI
import UIKit

struct AnnouncementNotificationToggle: View {
    @Environment(NotificationService.self)
    private var notifications
    @Environment(\.openURL)
    private var openURL
    @AppStorage(\.importantAnnouncementNotifications)
    private var isEnabled

    var body: some View {
        Toggle("Notify About Important Announcements", isOn: $isEnabled)
            .onChange(of: isEnabled) {
                if isEnabled {
                    Task { await notifications.requestSettingsAuthorizationIfNeeded() }
                }
            }
        if isEnabled, notifications.authorizationStatus == .denied,
           let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            Button("Open Notification Settings") {
                openURL(url)
            }
        }
    }
}
