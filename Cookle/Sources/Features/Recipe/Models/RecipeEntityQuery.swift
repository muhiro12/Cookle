import AppIntents
import CoreSpotlight
import SwiftData

struct RecipeEntityQuery: EntityStringQuery {
    // Picker candidates are bounded so a large collection cannot be loaded whole
    // into an App Intents process. Matches the Widgets query's existing limit.
    private static let suggestionLimit = 50

    @Dependency private var modelContainer: ModelContainer

    init() {
        _modelContainer = .init()
    }

    /// Uses an explicit container for app-local queries outside an intent execution.
    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    @MainActor
    func entities(for identifiers: [RecipeEntity.ID]) throws -> [RecipeEntity] {
        try RecipeStableIdentifierCodec.recipes(
            from: identifiers,
            context: modelContainer.mainContext
        )
        .compactMap(RecipeEntity.init)
    }

    @MainActor
    func entities(matching string: String) throws -> [RecipeEntity] {
        var descriptor = FetchDescriptor<Recipe>.recipes(.nameContains(string))
        descriptor.fetchLimit = Self.suggestionLimit
        let recipes = try modelContainer.mainContext.fetch(descriptor)
        return recipes.compactMap(RecipeEntity.init)
    }

    @MainActor
    func suggestedEntities() throws -> [RecipeEntity] {
        var descriptor = FetchDescriptor<Recipe>.recipes(.all)
        descriptor.fetchLimit = Self.suggestionLimit
        let recipes = try modelContainer.mainContext.fetch(descriptor)
        return recipes.compactMap(RecipeEntity.init)
    }
}

@available(iOS 27.0, macOS 27.0, *)
extension RecipeEntityQuery: IndexedEntityQuery {
    nonisolated func reindexEntities(
        for identifiers: [RecipeEntity.ID],
        indexDescription _: CSSearchableIndexDescription
    ) async throws {
        try await reindexRecipes(
            identifiers: identifiers
        )
    }

    nonisolated func reindexAllEntities(
        indexDescription _: CSSearchableIndexDescription
    ) async throws {
        try await reindexAllRecipes()
    }
}

private extension RecipeEntityQuery {
    /// Capture runs use an isolated sample store that must not reach Spotlight.
    @MainActor var maintainsSpotlightIndex: Bool {
        #if DEBUG
        !CookleCaptureConfiguration.isEnabled
        #else
        true
        #endif
    }

    @MainActor
    func reindexRecipes(
        identifiers: [RecipeEntity.ID]
    ) async throws {
        guard maintainsSpotlightIndex else {
            return
        }
        try await RecipeSpotlightIndexer.reindex(
            identifiers: identifiers,
            entities: entities(for: identifiers)
        )
    }

    @MainActor
    func reindexAllRecipes() async throws {
        guard maintainsSpotlightIndex else {
            return
        }
        try await RecipeSpotlightIndexer.replaceIndex(
            context: modelContainer.mainContext
        )
    }
}
