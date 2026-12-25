import Foundation

public extension CooklePreferences {
    /// The persisted app mode; fresh installations prefer adaptive timing.
    static var suggestionNotificationMode: RecipeSuggestionNotificationMode {
        RecipeSuggestionNotificationMode(
            rawValue: string(for: \.recipeSuggestionNotificationMode) ?? ""
        ) ?? .adaptive
    }

    /// Pauses or resumes suggestions while preserving the selected timing.
    static func setRecipeSuggestionsEnabled(_ isEnabled: Bool, in defaults: UserDefaults? = nil) {
        typealias Key = CookleUserDefaultsKeys.Standard
        let store = defaults ?? CooklePreferenceDomains.suggestions.resolveUserDefaults()
        let modeKey = Key.recipeSuggestionNotificationMode.rawValue
        let timingKey = Key.lastEnabledRecipeSuggestionMode.rawValue
        let mode = RecipeSuggestionNotificationMode(rawValue: store.string(forKey: modeKey) ?? "") ?? .adaptive
        let wasEnabled = mode != .off
        guard isEnabled != wasEnabled else {
            return
        }
        if isEnabled {
            let lastTiming = store.string(forKey: timingKey)
            let timing: RecipeSuggestionNotificationMode = lastTiming == RecipeSuggestionNotificationMode.fixed.rawValue
                ? .fixed
                : .adaptive
            store.set(timing.rawValue, forKey: modeKey)
        } else {
            store.set(mode.rawValue, forKey: timingKey)
            store.set(RecipeSuggestionNotificationMode.off.rawValue, forKey: modeKey)
        }
    }

    /// Run before recording the current app version or constructing services.
    /// Only the persistent domain distinguishes a new install from legacy Off.
    @discardableResult
    static func migrateSuggestionNotificationMode(
        domainName: String,
        in defaults: UserDefaults = .standard
    ) -> RecipeSuggestionNotificationMode {
        let values = defaults.persistentDomain(forName: domainName) ?? [:]
        let mode = RecipeSuggestionNotificationMode.migratedValue(from: values)
        let key = CookleUserDefaultsKeys.Standard.recipeSuggestionNotificationMode.rawValue
        if values[key] as? String != mode.rawValue {
            defaults.set(mode.rawValue, forKey: key)
        }
        return mode
    }
}
