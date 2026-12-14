import Foundation
import TipKit

@MainActor
@Observable
final class CookleTipController {
    private static let currentTipExperienceVersion = 2

    static var shouldSuppressPopoverTips: Bool {
        !usesLiveDatastore || ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    private static var usesLiveDatastore: Bool {
        #if DEBUG
        !CookleCaptureConfiguration.isEnabled
        #else
        true
        #endif
    }

    @ObservationIgnored private var settingsTipTasks = [Task<Void, Never>]()

    private(set) var isConfigured = false
    private(set) var isDailySuggestionTipEligible = false
    private(set) var isSubscriptionTipEligible = false
    private(set) var isShortcutsTipEligible = false

    func configureIfNeeded() throws {
        guard Self.usesLiveDatastore, !isConfigured else {
            return
        }

        let didMigrateTipExperience = try migrateTipExperienceIfNeeded()
        try Tips.configure([
            .displayFrequency(.daily),
            .datastoreLocation(.applicationDefault)
        ])

        if didMigrateTipExperience {
            CooklePreferences.set(
                Self.currentTipExperienceVersion,
                for: \.tipExperienceVersion
            )
        }
        isConfigured = true
    }

    func startObservingSettingsTipsIfNeeded() {
        guard isConfigured, !Self.shouldSuppressPopoverTips, settingsTipTasks.isEmpty else {
            return
        }

        refreshSettingsTipEligibility()
        // TipKit retains observation storage when a status stream is recreated on each presentation.
        settingsTipTasks = [
            observe(DailySuggestionTip(), eligibility: \.isDailySuggestionTipEligible),
            observe(SubscriptionTip(), eligibility: \.isSubscriptionTipEligible),
            observe(ShortcutsTip(), eligibility: \.isShortcutsTipEligible)
        ]
    }

    func donateDidOpenSubscription() {
        guard Self.usesLiveDatastore else {
            return
        }
        CookleTipEvents.didOpenSubscription.sendDonation()
    }

    func resetTips() throws {
        guard Self.usesLiveDatastore else {
            return
        }
        try Tips.resetDatastore()
        if !settingsTipTasks.isEmpty {
            refreshSettingsTipEligibility()
        }
    }

    deinit {
        for task in settingsTipTasks {
            task.cancel()
        }
    }
}

private extension CookleTipController {
    func refreshSettingsTipEligibility() {
        isDailySuggestionTipEligible = DailySuggestionTip().shouldDisplay
        isSubscriptionTipEligible = SubscriptionTip().shouldDisplay
        isShortcutsTipEligible = ShortcutsTip().shouldDisplay
    }

    func observe(
        _ tip: some Tip,
        eligibility: ReferenceWritableKeyPath<CookleTipController, Bool>
    ) -> Task<Void, Never> {
        Task { [weak self] in
            for await shouldDisplay in tip.shouldDisplayUpdates {
                self?[keyPath: eligibility] = shouldDisplay
            }
        }
    }

    func migrateTipExperienceIfNeeded() throws -> Bool {
        let storedVersion = CooklePreferences.int(
            for: \.tipExperienceVersion,
            default: .zero
        )
        guard storedVersion < Self.currentTipExperienceVersion else {
            return false
        }

        try Tips.resetDatastore()
        return true
    }
}
