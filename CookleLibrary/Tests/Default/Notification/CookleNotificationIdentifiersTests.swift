import CookleLibrary
import Testing

struct CookleNotificationIdentifiersTests {
    @Test(arguments: ["dailyRecipeSuggestion.20261022-dinner", "dailyRecipeSuggestionTest"])
    func canonical_suggestions_are_managed_even_without_metadata(_ identifier: String) {
        #expect(CookleNotificationIdentifiers.isManagedSuggestion(identifier: identifier, contentKind: nil))
    }

    @Test
    func request_ownership_does_not_depend_on_a_previous_spelling() {
        #expect(CookleNotificationIdentifiers.isManagedSuggestion(
            identifier: "an-arbitrary-request-id",
            contentKind: "recipeSuggestion"
        ))
        #expect(!CookleNotificationIdentifiers.isManagedSuggestion(
            identifier: "another-arbitrary-request-id",
            contentKind: "cookingTimer"
        ))
    }

    @Test
    func meal_suppression_only_applies_to_current_scheduled_suggestions() {
        #expect(CookleNotificationIdentifiers.isScheduledSuggestionIdentifier("dailyRecipeSuggestion.20261022-dinner"))
        #expect(!CookleNotificationIdentifiers.isScheduledSuggestionIdentifier("dailyRecipeSuggestionTest"))
    }

    @Test
    func unrelated_notifications_are_not_managed() {
        let identifier = "anotherFeature"
        #expect(!CookleNotificationIdentifiers.isManagedSuggestion(identifier: identifier, contentKind: nil))
        #expect(!CookleNotificationIdentifiers.isScheduledSuggestionIdentifier(identifier))
    }
}
