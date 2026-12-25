import Foundation

/// Datasets that can be loaded into an isolated fixture store.
public enum CookleSampleProfile: String, CaseIterable, Sendable {
    /// All current models with no records.
    case empty
    /// Five recipes and ten diary days, with optional photos.
    case ordinary
    /// Ordinary records with an expanded note and a long timed cooking step.
    case longText
    /// Ordinary records plus 500 numbered recipes with no extra image payloads.
    case largeLibrary

    private static let captureReferenceTimestamp: TimeInterval = 1_789_387_200

    /// Default reference time for repeatable capture and automated verification.
    public static let captureReferenceDate = Date(timeIntervalSince1970: captureReferenceTimestamp)

    /// Prepares the primary Watch recipe without a SwiftData store.
    public func watchRecipe(
        updatedAt: Date = captureReferenceDate,
        locale: Locale? = nil
    ) -> RecentRecipe? {
        guard self != .empty else {
            return nil
        }
        let id = SampleRecipeID.spaghettiCarbonara
        let definition = id.definition(profile: self, locale: locale)
        return .init(
            recipeID: "sample-\(id.rawValue)",
            title: definition.name,
            steps: definition.steps,
            updatedAt: updatedAt,
            ingredients: definition.ingredients.map { [$0.ingredient, $0.amount].joined(separator: "  ") },
            note: definition.note
        )
    }
}
