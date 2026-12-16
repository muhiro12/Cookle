import Foundation
import MHPlatformCore

/// App-owned preference descriptors used by Cookle targets.
public extension MHPreferenceDescriptors {
    /// Whether this device may deliver announcement notifications.
    var announcementNotifications: MHBoolPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.announcementNotifications.rawValue,
            defaultSelection: CooklePreferenceDomains.standard,
            default: true
        )
    }

    /// The accepted local request to reconcile when the app is next active.
    var pendingAnnouncementReminder: MHCodablePreferenceDescriptor<CookleAnnouncementReminder> {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.pendingAnnouncementReminder.rawValue,
            defaultSelection: CooklePreferenceDomains.standard
        )
    }

    /// Announcements whose notification opportunity has been used on this device.
    var notifiedAnnouncementIDs: MHCodablePreferenceDescriptor<Set<String>> {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.notifiedAnnouncementIDs.rawValue,
            defaultSelection: CooklePreferenceDomains.standard
        )
    }

    /// Published announcements whose bodies have appeared on this device.
    var readAnnouncementIDs: MHCodablePreferenceDescriptor<Set<String>> {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.readAnnouncementIDs.rawValue,
            defaultSelection: CooklePreferenceDomains.standard
        )
    }

    /// Subscription entitlement mirror stored in the standard app domain.
    var isSubscribeOn: MHBoolPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.isSubscribeOn.rawValue,
            defaultSelection: CooklePreferenceDomains.standard,
            default: false
        )
    }

    /// Whether the main app uses simpler lists, forms, and actions on this device.
    var usesSimpleAppearance: MHBoolPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.usesSimpleAppearance.rawValue,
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

    /// Timing to restore when recipe suggestions are turned back on.
    var lastEnabledRecipeSuggestionMode: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.lastEnabledRecipeSuggestionMode.rawValue,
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

    /// Last launched app version stored in the standard app domain.
    var lastLaunchedAppVersion: MHStringPreferenceDescriptor {
        .init(
            storageKey: CookleUserDefaultsKeys.Standard.lastLaunchedAppVersion.rawValue,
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
