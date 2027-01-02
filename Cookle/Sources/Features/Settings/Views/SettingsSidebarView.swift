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
    @Environment(CookleTipController.self)
    private var tipController
    @Environment(CookleAppLogging.self)
    private var logging
    @Environment(SettingsActionService.self)
    private var settingsActionService

    @AppStorage(\.isSubscribeOn)
    private var isSubscribeOn
    @AppStorage(\.usesSimpleAppearance)
    private var usesSimpleAppearance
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
                        CloseButton {
                            logging.recordSettings(.closeActivated)
                        }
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
                    if shouldShowDailySuggestionTip {
                        TipView(dailySuggestionTip)
                    }
                    NavigationLink(value: SettingsContent.notifications) {
                        Text("Notifications")
                    }
                    Toggle("Simple Appearance", isOn: $usesSimpleAppearance)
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
                shortcutsSection
            }
            // A custom row background obscures the system's selected-row fill.
            .mhListChrome(.native, background: sidebarBackground)
        }
    }

    @ViewBuilder var shortcutsSection: some View {
        #if os(iOS)
        ShortcutsLinkSection(tip: shouldShowShortcutsTip ? shortcutsTip : nil)
        #endif
    }

    @ViewBuilder var subscriptionSection: some View {
        if !isSubscribeOn {
            Section {
                if shouldShowSubscriptionTip {
                    TipView(subscriptionTip)
                }
                NavigationLink(value: SettingsContent.subscription) {
                    Text("Subscription")
                }
            }
        }
    }

    @ViewBuilder var iCloudSection: some View {
        #if DEBUG
        Section {
            Text("Development data does not sync with iCloud.")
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
            #if os(macOS)
            NavigationLink(value: SettingsContent.mcp) {
                Text(verbatim: "MCP")
            }
            #endif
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
