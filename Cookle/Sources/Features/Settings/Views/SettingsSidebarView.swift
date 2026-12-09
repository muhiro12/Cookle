import MHPlatform
import MHUI
import SwiftData
import SwiftUI
import TipKit

struct SettingsSidebarView: View {
    private let model: SettingsScreenModel

    @Environment(\.cookleSplitSidebarBackground)
    private var sidebarBackground

    @Environment(\.modelContext)
    private var context
    @Environment(\.isPresented)
    private var isPresented
    @Environment(\.openURL)
    private var openURL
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
        @Bindable var model = model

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
            .task {
                await model.observeDailySuggestionTipEligibility(
                    dailySuggestionTip
                )
            }
            .task {
                await model.observeSubscriptionTipEligibility(
                    subscriptionTip
                )
            }
            .task {
                await model.observeShortcutsTipEligibility(
                    shortcutsTip
                )
            }
            .onChange(of: suggestionMode) {
                refreshTipEligibility()
            }
            .onChange(of: isSubscribeOn) {
                refreshTipEligibility()
            }
            .onChange(of: content) {
                if content == .subscription {
                    tipController.donateDidOpenSubscription()
                }
            }
            .onAppear {
                refreshTipEligibility()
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
                    tip: currentSettingsTip(
                        for: shortcutsTip,
                        isEligible: shouldShowShortcutsTip
                    )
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
            currentSettingsTip(for: dailySuggestionTip, isEligible: shouldShowDailySuggestionTip),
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
                    currentSettingsTip(
                        for: subscriptionTip,
                        isEligible: shouldShowSubscriptionTip
                    ),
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
                    refreshTipEligibility()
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
        suggestionMode == RecipeSuggestionNotificationMode.off.rawValue && model.isDailySuggestionTipEligible
    }

    var shouldShowSubscriptionTip: Bool {
        isSubscribeOn == false
            && shouldShowDailySuggestionTip == false
            && model.isSubscriptionTipEligible
    }

    var shouldShowShortcutsTip: Bool {
        shouldShowDailySuggestionTip == false
            && shouldShowSubscriptionTip == false
            && model.isShortcutsTipEligible
    }

    func refreshTipEligibility() {
        model.refreshTipEligibility(
            dailySuggestionTip: dailySuggestionTip,
            subscriptionTip: subscriptionTip,
            shortcutsTip: shortcutsTip
        )
    }

    func currentSettingsTip<T: Tip>(
        for tip: T,
        isEligible: Bool
    ) -> (any Tip)? {
        guard isEligible else {
            return nil
        }

        return model.currentTip(
            for: tip,
            context: .init(
                dailySuggestionTipID: dailySuggestionTip.id,
                subscriptionTipID: subscriptionTip.id,
                shortcutsTipID: shortcutsTip.id,
                shouldShowDailySuggestionTip: shouldShowDailySuggestionTip,
                shouldShowSubscriptionTip: shouldShowSubscriptionTip,
                shouldShowShortcutsTip: shouldShowShortcutsTip
            )
        )
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    NavigationStack {
        SettingsSidebarView(model: .init())
    }
}
