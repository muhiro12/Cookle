import Foundation

/// Identifiers shared by notification producers and response adapters.
public enum CookleNotificationIdentifiers {
    /// Local delivery namespace for announcements.
    public static let announcementIdentifierPrefix = "announcement."
    /// A single replaceable slot, distinct from all legacy per-notice identifiers.
    public static let announcementReminder = "unreadAnnouncementReminder"
    /// Prefix separating the suggestion name from its occurrence identifier.
    public static let suggestionIdentifierPrefix = "dailyRecipeSuggestion."
    /// Request identifier for the Settings preview notification.
    public static let testSuggestionIdentifier = "dailyRecipeSuggestionTest"
    /// Thread grouping recipe suggestions.
    public static let suggestionThreadIdentifier = "dailyRecipeSuggestion"
    /// Category used by new recipe suggestions.
    public static let suggestionCategoryIdentifier = "dailyRecipeSuggestion"
    /// Action that opens the recipe browser.
    public static let browseRecipesActionIdentifier = "browseRecipes"
    /// Payload kind identifying recipe suggestions independently of request IDs.
    public static let recipeSuggestionContentKind = "recipeSuggestion"

    /// Whether the request belongs to suggestion synchronization or cleanup.
    public static func isManagedSuggestion(
        identifier: String,
        contentKind: String?
    ) -> Bool {
        identifier.hasPrefix(suggestionIdentifierPrefix)
            || identifier == testSuggestionIdentifier
            || contentKind == recipeSuggestionContentKind
    }

    /// Whether meal-usage suppression applies to a scheduled suggestion.
    public static func isScheduledSuggestionIdentifier(_ identifier: String) -> Bool {
        identifier.hasPrefix(suggestionIdentifierPrefix)
    }
}
