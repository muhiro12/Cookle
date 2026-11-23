import Foundation
import MHPlatformCore

/// App-owned preference descriptors used by Cookle targets.
public extension MHPreferenceDescriptors {
    /// Subscription entitlement mirror stored in the standard app domain.
    var isSubscribeOn: MHBoolPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.isSubscribeOn.rawValue,
            defaultSelection: CooklePreferenceDomains.standard,
            default: false
        )
    }

    /// User's iCloud sync choice, retained independently of subscription access.
    var isICloudOn: MHBoolPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.isICloudOn.rawValue,
            defaultSelection: CooklePreferenceDomains.standard,
            default: false
        )
    }

    /// Daily recipe suggestion notification enablement.
    var isDailyRecipeSuggestionNotificationOn: MHBoolPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.isDailyRecipeSuggestionNotificationOn.rawValue,
            defaultSelection: CooklePreferenceDomains.standard,
            default: false
        )
    }

    /// Off, one fixed daily time, or adaptive meal timing.
    var recipeSuggestionNotificationMode: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.recipeSuggestionNotificationMode.rawValue,
            defaultSelection: CooklePreferenceDomains.suggestions
        )
    }

    /// Device-local adaptive observations, accepted times, and per-meal activity.
    var adaptiveRecipeSuggestionState: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.adaptiveRecipeSuggestionState.rawValue,
            defaultSelection: CooklePreferenceDomains.suggestions
        )
    }

    /// Preferred hour for daily recipe suggestion notifications.
    var dailyRecipeSuggestionHour: MHIntPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.dailyRecipeSuggestionHour.rawValue,
            defaultSelection: CooklePreferenceDomains.suggestions,
            default: DailySuggestionTimePolicy.defaultHour
        )
    }

    /// Preferred minute for daily recipe suggestion notifications.
    var dailyRecipeSuggestionMinute: MHIntPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.dailyRecipeSuggestionMinute.rawValue,
            defaultSelection: CooklePreferenceDomains.suggestions,
            default: .zero
        )
    }

    /// TipKit experience version marker.
    var tipExperienceVersion: MHIntPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.tipExperienceVersion.rawValue,
            defaultSelection: CooklePreferenceDomains.standard,
            default: .zero
        )
    }

    /// Last opened recipe identifier shared with widgets and intents.
    var lastOpenedRecipeID: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.AppGroup.lastOpenedRecipeID.rawValue,
            defaultSelection: CooklePreferenceDomains.shared
        )
    }

    /// Last launched app version stored in the standard app domain.
    var lastLaunchedAppVersion: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.lastLaunchedAppVersion.rawValue,
            defaultSelection: CooklePreferenceDomains.standard
        )
    }

    /// Active cooking session snapshot stored in the standard app domain.
    var activeCookingSessionSnapshot: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.activeCookingSessionSnapshot.rawValue,
            defaultSelection: CooklePreferenceDomains.standard
        )
    }

    /// Durable cooking session sync state stored in the standard app domain.
    var cookingSessionState: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.cookingSessionState.rawValue,
            defaultSelection: CooklePreferenceDomains.standard
        )
    }

    /// Recently opened recipe identifiers used to prepare the Watch catalog.
    var recentRecipeIDs: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.recentRecipeIDs.rawValue,
            defaultSelection: CooklePreferenceDomains.standard
        )
    }

    /// The last accepted recent recipe catalog cached on Watch.
    var recentRecipeCatalog: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.recentRecipeCatalog.rawValue,
            defaultSelection: CooklePreferenceDomains.standard
        )
    }

    /// One-time maintenance flag for detached parent-owned object cleanup.
    var detachedObjectCleanupCompleted: MHBoolPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.detachedObjectCleanupCompleted.rawValue,
            defaultSelection: CooklePreferenceDomains.standard,
            default: false
        )
    }

    /// Preferred recipe browse sort selection stored in the standard app domain.
    var recipeBrowseSortSelection: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.recipeBrowseSortSelection.rawValue,
            defaultSelection: CooklePreferenceDomains.standard
        )
    }

    /// Retired recipe-generation preference retained for storage-key compatibility.
    var isRecipeGenerationOnDeviceOnly: MHBoolPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.isRecipeGenerationOnDeviceOnly.rawValue,
            defaultSelection: CooklePreferenceDomains.standard,
            default: false
        )
    }

    /// Pending deep link handoff shared across app targets.
    var pendingIntentDeepLinkURL: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.AppGroup.pendingIntentDeepLinkURL.rawValue,
            defaultSelection: CooklePreferenceDomains.shared
        )
    }
}
