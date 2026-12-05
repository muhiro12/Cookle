import SwiftUI
import UIKit

struct SettingsNotificationsView: View {
    let model: SettingsScreenModel

    @Environment(NotificationService.self)
    private var notifications
    @Environment(SettingsActionService.self)
    private var settingsActionService
    @Environment(\.openURL)
    private var openURL
    @Environment(\.scenePhase)
    private var scenePhase

    var body: some View {
        Form {
            Section {
                Button {
                    changeAuthorization()
                } label: {
                    LabeledContent {
                        if notifications.isAuthorizationGranted {
                            Text("On")
                        } else {
                            Text("Off")
                        }
                    } label: {
                        if notifications.authorizationStatus == .notDetermined {
                            Text("Allow notifications")
                        } else {
                            Text("Open Notification Settings")
                        }
                    }
                    .cookleButtonRowContent()
                }
            } footer: {
                if !notifications.isAuthorizationGranted {
                    Text("Allow notifications in iOS to choose which notifications you receive.")
                }
            }
            Section {
                AnnouncementNotificationToggle()
            }
            SettingsRecipeSuggestionsSection(model: model)
        }
        .navigationTitle("Notifications")
        .task(id: scenePhase) {
            if scenePhase == .active {
                await model.prepareNotificationSettings(settingsActionService: settingsActionService)
            }
        }
    }

    private func changeAuthorization() {
        if notifications.authorizationStatus == .notDetermined {
            Task { await notifications.requestSettingsAuthorizationIfNeeded() }
        } else if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
            openURL(url)
        }
    }
}
