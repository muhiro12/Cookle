import Foundation

/// The bounded list of recently opened recipes sent from iPhone to Watch.
///
/// The phone is authoritative: an empty decoded catalog means there are no
/// usable recent recipes, while a missing or unreadable payload means the
/// Watch keeps its last accepted catalog.
public struct RecentRecipeCatalog: Codable, Equatable, Sendable {
    public static let contextKey = "recentRecipeCatalog"

    /// The format this build writes and understands.
    public static let supportedFormatVersion = 2
    private static let legacyMaximumRecipeCount = 5
    /// The maximum encoded size, within the application context budget.
    public static let maximumEncodedByteCount = 24_000

    /// The format this catalog was written with.
    public let formatVersion: Int
    /// Recipes ordered most recently opened first.
    public let recipes: [RecentRecipe]
    /// When the phone prepared this catalog.
    public let generatedAt: Date

    public init(
        recipes: [RecentRecipe],
        generatedAt: Date
    ) {
        self.formatVersion = Self.supportedFormatVersion
        self.recipes = recipes
        self.generatedAt = generatedAt
    }

    /// Builds a catalog from recipes ordered most recent first.
    ///
    /// Skips duplicate, empty, and oversized recipes so each accepted recipe arrives in full.
    public static func bounded(
        _ candidates: some Sequence<RecentRecipe>,
        generatedAt: Date
    ) -> Self {
        var seenRecipeIDs = Set<String>()
        var acceptedRecipes = [RecentRecipe]()
        let encoder = JSONEncoder()
        let emptyCatalog = Self(recipes: [], generatedAt: generatedAt)
        guard let header = try? encoder.encode(emptyCatalog) else {
            return emptyCatalog
        }
        var remainingBytes = maximumEncodedByteCount - header.count
        for candidate in candidates {
            guard candidate.hasReadableContent,
                  seenRecipeIDs.insert(candidate.recipeID).inserted else {
                continue
            }
            // The empty catalog already includes the array brackets.
            let separatorBytes = acceptedRecipes.isEmpty ? 0 : 1
            guard let encoded = try? encoder.encode(candidate),
                  encoded.count + separatorBytes <= remainingBytes else {
                continue
            }
            remainingBytes -= encoded.count + separatorBytes
            acceptedRecipes.append(candidate)
        }
        return .init(
            recipes: acceptedRecipes,
            generatedAt: generatedAt
        )
    }

    /// Decodes a catalog, returning `nil` for malformed, unsupported, or
    /// oversized payloads so the receiver keeps its last accepted catalog.
    public static func decoded(
        from value: String
    ) -> Self? {
        guard value.utf8.count <= maximumEncodedByteCount,
              let data = value.data(using: .utf8),
              let catalog = try? JSONDecoder().decode(
                Self.self,
                from: data
              ),
              [1, supportedFormatVersion].contains(catalog.formatVersion),
              catalog.formatVersion != 1 || catalog.recipes.count <= legacyMaximumRecipeCount,
              Set(catalog.recipes.map(\.recipeID)).count == catalog.recipes.count,
              catalog.recipes.allSatisfy({ !$0.recipeID.isEmpty }) else {
            return nil
        }
        if catalog.formatVersion == 1 {
            // A steps-only cache could include recipes containing only blank lines.
            return .init(recipes: catalog.recipes.filter(\.hasReadableContent), generatedAt: catalog.generatedAt)
        }
        return catalog.recipes.allSatisfy(\.hasReadableContent) ? catalog : nil
    }

    /// Encodes the catalog for transport or caching.
    public func encodedString() -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(self) else {
            return nil
        }
        return String(
            data: data,
            encoding: .utf8
        )
    }
}
