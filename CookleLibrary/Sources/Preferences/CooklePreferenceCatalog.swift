import Foundation
import MHPlatformCore

/// Library-owned catalog for primitive Cookle preference descriptors.
public enum CooklePreferenceCatalog {
    /// Returns primitive preference descriptors owned by the Cookle library.
    public static var primitiveDescriptors: [any MHStorageDescriptorProtocol] {
        let descriptors = MHPreferenceDescriptors()
        return [
            descriptors.announcementNotifications,
            descriptors.pendingAnnouncementReminder,
            descriptors.notifiedAnnouncementIDs,
            descriptors.readAnnouncementIDs,
            descriptors.isSubscribeOn,
            descriptors.usesSimpleAppearance,
            descriptors.isICloudOn,
            descriptors.isDailyRecipeSuggestionNotificationOn,
            descriptors.recipeSuggestionNotificationMode,
            descriptors.lastEnabledRecipeSuggestionMode,
            descriptors.adaptiveRecipeSuggestionState,
            descriptors.dailyRecipeSuggestionHour,
            descriptors.dailyRecipeSuggestionMinute,
            descriptors.tipExperienceVersion,
            descriptors.lastLaunchedAppVersion,
            descriptors.recentRecipeCatalog,
            descriptors.detachedObjectCleanupCompleted,
            descriptors.recipeBrowseSortSelection,
            descriptors.isRecipeGenerationOnDeviceOnly,
            descriptors.pendingIntentDeepLinkURL
        ]
    }
}
