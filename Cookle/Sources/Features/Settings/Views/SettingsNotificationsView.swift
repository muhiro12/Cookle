import MHPlatform
import SwiftUI
#if os(iOS)
import UIKit
#endif

struct SettingsNotificationsView: View {
    private enum PendingChange: Equatable {
        case setEnabled(Bool)
        case awaitingSettings
    }

    let model: SettingsScreenModel

    @Environment(NotificationService.self)
    private var notifications
    @Environment(SettingsActionService.self)
    private var settingsActionService
    @Environment(\.openURL)
    private var openURL
    @Environment(\.scenePhase)
    private var scenePhase

    @AppStorage(\.announcementNotifications)
    private var announcementsEnabled
    @AppStorage(\.recipeSuggestionNotificationMode, default: "adaptive")
    private var suggestionMode

    @State private var pendingChange: PendingChange?

    var body: some View {
        Form {
            Section {
                Toggle("Receive Notifications", isOn: receivesNotifications)
                    .disabled(pendingChange != nil)
            } footer: {
                if !isEnabled {
                    if notifications.authorizationStatus == .denied {
                        Text("Turn this on to open iOS Settings and allow notifications.")
                    } else {
                        Text("Turn this on to receive announcements and recipe suggestions.")
                    }
                }
            }
            Section {
                Toggle(
                    "Notify About Announcements",
                    isOn: notifications.isAuthorizationGranted ? $announcementsEnabled : .constant(false)
                )
            }
            .disabled(!canEditCategories)
            SettingsRecipeSuggestionsSection(model: model)
                .disabled(!canEditCategories)
        }
        .navigationTitle("Notifications")
        .task(id: pendingChange) {
            if case let .setEnabled(enabled) = pendingChange {
                await applyChange(enabled)
            }
        }
        .task(id: scenePhase) {
            if scenePhase == .active {
                await refreshOnActivation()
            }
        }
        .onDisappear {
            pendingChange = nil
        }
    }

    private var isEnabled: Bool {
        let suggestionsEnabled = suggestionMode != RecipeSuggestionNotificationMode.off.rawValue
        return notifications.isAuthorizationGranted && (announcementsEnabled || suggestionsEnabled)
    }

    private var canEditCategories: Bool {
        isEnabled && pendingChange == nil
    }

    private var receivesNotifications: Binding<Bool> {
        .init {
            isEnabled
        } set: { enabled in
            pendingChange = .setEnabled(enabled)
        }
    }

    private func setBothCategories(_ enabled: Bool) {
        announcementsEnabled = enabled
        CooklePreferences.setRecipeSuggestionsEnabled(enabled)
    }

    private func applyChange(_ enabled: Bool) async {
        await notifications.refreshAuthorizationStatus()
        guard !Task.isCancelled else {
            return
        }
        if !enabled {
            if notifications.isAuthorizationGranted {
                setBothCategories(false)
            }
            pendingChange = nil
            return
        }
        #if os(iOS)
        let notificationSettingsURL = URL(string: UIApplication.openNotificationSettingsURLString)
        #elseif os(macOS)
        let notificationSettingsURL = URL(
            string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension"
        )
        #endif
        if notifications.authorizationStatus == .denied,
           let url = notificationSettingsURL {
            pendingChange = .awaitingSettings
            openURL(url) { opened in
                if !opened {
                    pendingChange = nil
                }
            }
            return
        }
        if notifications.authorizationStatus == .notDetermined {
            await notifications.requestSettingsAuthorizationIfNeeded()
        }
        guard !Task.isCancelled else {
            return
        }
        finishEnableRequest()
    }

    private func refreshOnActivation() async {
        let returningFromSettings = pendingChange == .awaitingSettings
        await model.prepareNotificationSettings(settingsActionService: settingsActionService)
        if returningFromSettings, !Task.isCancelled, pendingChange == .awaitingSettings {
            finishEnableRequest()
        }
    }

    private func finishEnableRequest() {
        if notifications.isAuthorizationGranted {
            setBothCategories(true)
        }
        pendingChange = nil
    }
}
