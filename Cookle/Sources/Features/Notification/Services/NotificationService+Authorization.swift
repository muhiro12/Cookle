import UserNotifications

extension NotificationService {
    var isAuthorizationGranted: Bool {
        isAuthorizationGranted(
            authorizationStatus
        )
    }

    var authorizationOptions: UNAuthorizationOptions {
        [
            .alert,
            .sound,
            .providesAppNotificationSettings
        ]
    }
}
