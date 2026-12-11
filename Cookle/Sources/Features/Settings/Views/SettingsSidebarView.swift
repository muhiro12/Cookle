import MHPlatform
import MHUI
import SwiftData
import SwiftUI

struct SettingsSidebarView: View {
    private let model: SettingsScreenModel

    @Environment(\.cookleSplitSidebarBackground)
    private var sidebarBackground

    @Environment(\.modelContext)
    private var context
    @Environment(\.isPresented)
    private var isPresented
    @Environment(CookleTipController.self)
    private var tipController
    @Environment(SettingsActionService.self)
    private var settingsActionService

    @AppStorage(\.isSubscribeOn)
    private var isSubscribeOn
    @AppStorage(\.isICloudOn)
    private var isICloudOn
    @AppStorage(\.recipeSuggestionNotificationMode, default: "adaptive")
    private var suggestionMode

    @Binding private var content: SettingsContent?

    private let dailySuggestionTip = DailySuggestionTip()
    private let subscriptionTip = SubscriptionTip()
    private let shortcutsTip = ShortcutsTip()

    var body: some View {
        settingsList
            .cookleTopLevelNavigationChrome("Settings")
            .toolbar {
                ToolbarItem {
                    if isPresented {
                        CloseButton()
                    }
                }
            }
            .settingsDataManagementDialogs(
                model: model,
                modelContainer: context.container,
                settingsActionService: settingsActionService,
                isICloudEnabled: context.container.isICloudSyncEnabled
            )
            .onChange(of: content) {
                if content == .subscription {
                    tipController.donateDidOpenSubscription()
                }
            }
            .onAppear {
                tipController.startObservingSettingsTipsIfNeeded()
            }
    }

    var settingsList: some View {
        ActiveAnnouncements { _, unreadCount in
            List(selection: $content) {
                Section {
                    NavigationLink(value: SettingsContent.announcements) {
                        Text("Announcements")
                    }
                    .badge(unreadCount)
                    .tag(SettingsContent.announcements)
                    notificationsLink
                }
                subscriptionSection
                iCloudSection
                SettingsDataManagementSection(
                    model: model,
                    modelContainer: context.container,
                    settingsActionService: settingsActionService,
                    isICloudEnabled: context.container.isICloudSyncEnabled
                )
                generalSection
                ShortcutsLinkSection(
                    tip: shouldShowShortcutsTip ? shortcutsTip : nil
                )
            }
            // A custom row background obscures the system's selected-row fill.
            .mhListChrome(.native, background: sidebarBackground)
        }
    }

    private var notificationsLink: some View {
        NavigationLink(value: SettingsContent.notifications) {
            Text("Notifications")
        }
        .cooklePopoverTip(
            shouldShowDailySuggestionTip ? dailySuggestionTip : nil,
            arrowEdge: .top
        )
    }

    @ViewBuilder var subscriptionSection: some View {
        if !isSubscribeOn {
            Section {
                NavigationLink(value: SettingsContent.subscription) {
                    Text("Subscription")
                }
                .cooklePopoverTip(
                    shouldShowSubscriptionTip ? subscriptionTip : nil,
                    arrowEdge: .top
                )
            }
        }
    }

    @ViewBuilder var iCloudSection: some View {
        #if DEBUG
        Section {
            Text("Development data stays on this device.")
        }
        #else
        SettingsICloudSection(
            isICloudOn: $isICloudOn,
            isSubscriptionActive: isSubscribeOn,
            isICloudConfigured: context.container.isICloudSyncEnabled
        )
        #endif
    }

    var generalSection: some View {
        Section {
            NavigationLink(value: SettingsContent.advanced) {
                Text("Advanced")
            }
            NavigationLink(value: SettingsContent.license) {
                Text("Licenses")
            }
            if let policyURL = CooklePrivacyConfiguration.policyURL {
                Link("Privacy Policy", destination: policyURL)
            }
            AdsPrivacyOptionsButton { message in
                model.errorMessage = message
            }
            Button("Show tips again") {
                do {
                    try tipController.resetTips()
                } catch {
                    model.errorMessage = error.localizedDescription
                }
            }
        } footer: {
            Text("Version \(appVersion) (Build \(buildNumber))")
        }
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
    }

    init(
        model: SettingsScreenModel,
        selection: Binding<SettingsContent?> = .constant(nil)
    ) {
        self.model = model
        self._content = selection
    }
}

private extension SettingsSidebarView {
    var shouldShowDailySuggestionTip: Bool {
        suggestionMode == RecipeSuggestionNotificationMode.off.rawValue && tipController.isDailySuggestionTipEligible
    }

    var shouldShowSubscriptionTip: Bool {
        isSubscribeOn == false
            && shouldShowDailySuggestionTip == false
            && tipController.isSubscriptionTipEligible
    }

    var shouldShowShortcutsTip: Bool {
        shouldShowDailySuggestionTip == false
            && shouldShowSubscriptionTip == false
            && tipController.isShortcutsTipEligible
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    NavigationStack {
        SettingsSidebarView(model: .init())
    }
}
