import Foundation

/// Semantic recipe identities that stay stable across stores and localizations.
public enum SampleRecipeID: String, CaseIterable, Sendable {
    case spaghettiCarbonara
    case beefStew
    case chickenStirFry
    case vegetableSoup
    case pancakes

    /// Resolves this fixture's display name in the same way as the sample store.
    public func displayName(locale: Locale? = nil) -> String {
        definition(profile: .ordinary, locale: locale).name
    }
}

extension SampleRecipeID {
    func definition(profile: CookleSampleProfile, locale: Locale?) -> SampleRecipeDefinition {
        switch self {
        case .spaghettiCarbonara:
            Self.makeSpaghettiCarbonara(profile: profile, locale: locale)
        case .beefStew:
            Self.makeBeefStew(locale: locale)
        case .chickenStirFry:
            Self.makeChickenStirFry(locale: locale)
        case .vegetableSoup:
            Self.makeVegetableSoup(locale: locale)
        case .pancakes:
            Self.makePancakes(locale: locale)
        }
    }
}
