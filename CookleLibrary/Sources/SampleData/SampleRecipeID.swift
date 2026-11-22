import Foundation

/// Semantic recipe identities that stay stable across stores and localizations.
public enum SampleRecipeID: String, CaseIterable, Sendable {
    case spaghettiCarbonara
    case beefStew
    case chickenStirFry
    case vegetableSoup
    case pancakes
}

extension SampleRecipeID {
    func definition(locale: Locale?) -> SampleRecipeDefinition {
        switch self {
        case .spaghettiCarbonara:
            Self.makeSpaghettiCarbonara(locale: locale)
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
