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

    private(set) var isConfigured = false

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

    func donateDidOpenDiaryForm() {
        guard Self.usesLiveDatastore else {
            return
        }
        CookleTipEvents.didOpenDiaryForm.sendDonation()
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
    }
}

private extension CookleTipController {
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
