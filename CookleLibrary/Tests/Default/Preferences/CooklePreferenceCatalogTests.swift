@testable import CookleLibrary
import Foundation
import MHPlatformCore
import Testing

struct CooklePreferenceCatalogTests {
    @Test
    func storageKeys_areOpaqueAndUnique() {
        let storageKeys = CookleUserDefaultsKeys.allStorageKeys

        #expect(storageKeys.isEmpty == false)
        #expect(Set(storageKeys).count == storageKeys.count)

        for storageKey in storageKeys {
            #expect(
                storageKey.range(
                    of: "^[A-Za-z0-9]{8}$",
                    options: .regularExpression
                ) != nil
            )
        }
    }

    @Test
    func primitiveDescriptorCatalog_usesExpectedStorageKeys() {
        let primitiveDescriptorKeys = CooklePreferenceCatalog.primitiveDescriptors.map(\.storageKey)
        let descriptors = MHPreferenceDescriptors()
        let expectedKeys = [
            descriptors.announcementNotifications.storageKey,
            descriptors.pendingAnnouncementReminder.storageKey,
            descriptors.notifiedAnnouncementIDs.storageKey,
            descriptors.readAnnouncementIDs.storageKey,
            descriptors.isSubscribeOn.storageKey,
            CookleUserDefaultsKeys.Standard.usesSimpleAppearance.rawValue,
            descriptors.isICloudOn.storageKey,
            descriptors.isDailyRecipeSuggestionNotificationOn.storageKey,
            descriptors.recipeSuggestionNotificationMode.storageKey,
            descriptors.lastEnabledRecipeSuggestionMode.storageKey,
            descriptors.adaptiveRecipeSuggestionState.storageKey,
            descriptors.dailyRecipeSuggestionHour.storageKey,
            descriptors.dailyRecipeSuggestionMinute.storageKey,
            descriptors.tipExperienceVersion.storageKey,
            descriptors.lastLaunchedAppVersion.storageKey,
            descriptors.recentRecipeCatalog.storageKey,
            descriptors.detachedObjectCleanupCompleted.storageKey,
            descriptors.recipeBrowseSortSelection.storageKey,
            descriptors.isRecipeGenerationOnDeviceOnly.storageKey,
            descriptors.pendingIntentDeepLinkURL.storageKey
        ]

        #expect(Set(primitiveDescriptorKeys) == Set(expectedKeys))
        #expect(Set(primitiveDescriptorKeys).isSubset(of: Set(CookleUserDefaultsKeys.allStorageKeys)))
    }

    @Test
    func primitiveDescriptors_keepExpectedDefaultSelections() {
        let descriptors = MHPreferenceDescriptors()

        #expect(descriptors.readAnnouncementIDs.defaultSelection == .standard)
        #expect(descriptors.isSubscribeOn.defaultSelection == .standard)
        #expect(descriptors.usesSimpleAppearance.defaultSelection == .standard)
        #expect(descriptors.usesSimpleAppearance.defaultValue == false)
        #expect(descriptors.isICloudOn.defaultSelection == .standard)
        #expect(descriptors.isDailyRecipeSuggestionNotificationOn.defaultSelection == .standard)
        #expect(descriptors.recipeSuggestionNotificationMode.defaultSelection == .standard)
        #expect(descriptors.adaptiveRecipeSuggestionState.defaultSelection == .standard)
        #expect(descriptors.dailyRecipeSuggestionHour.defaultSelection == .standard)
        #expect(descriptors.dailyRecipeSuggestionMinute.defaultSelection == .standard)
        #expect(descriptors.tipExperienceVersion.defaultSelection == .standard)
        #expect(descriptors.lastLaunchedAppVersion.defaultSelection == .standard)
        #expect(descriptors.recentRecipeCatalog.defaultSelection == .standard)
        #expect(descriptors.detachedObjectCleanupCompleted.defaultSelection == .standard)
        #expect(descriptors.recipeBrowseSortSelection.defaultSelection == .standard)
        #expect(descriptors.isRecipeGenerationOnDeviceOnly.defaultSelection == .standard)
        #expect(
            descriptors.pendingIntentDeepLinkURL.defaultSelection
                == .suite(UserDefaults.appGroupIdentifier)
        )
    }
}
