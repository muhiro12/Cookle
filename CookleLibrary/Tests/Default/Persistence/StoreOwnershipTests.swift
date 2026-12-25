@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct StoreOwnershipTests {
    @Test
    func extension_does_not_create_missing_store() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        #expect(throws: (any Error).self) {
            try ModelContainerFactory.makeReadOnlyContainer(url: url)
        }
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test
    func extension_reads_existing_store_but_cannot_save() throws {
        let directory = try makeDirectory()
        let url = directory.appendingPathComponent("default.store")
        try seedDetachedRows(at: url)
        let container = try ModelContainerFactory.makeReadOnlyContainer(url: url)
        let context = ModelContext(container)
        #expect(try context.fetchCount(FetchDescriptor<IngredientObject>()) == 1)
        _ = try Ingredient.create(context: context, value: "Must not persist")
        // Runtimes may reject or ignore a read-only save; persisted data is the contract.
        try? context.save()
        context.rollback()

        let reopened = ModelContext(try ModelContainerFactory.makeReadOnlyContainer(url: url))
        #expect(try reopened.fetchCount(.ingredients(.valueIs("Must not persist"))) == 0)
        #expect(try reopened.fetchCount(FetchDescriptor<IngredientObject>()) == 1)
    }

    @Test
    func app_startup_preserves_rows_with_missing_parents() throws {
        let directory = try makeDirectory()
        let url = directory.appendingPathComponent("default.store")
        try seedDetachedRows(at: url)
        try openApp(at: url)
        let container = try ModelContainerFactory.makeReadOnlyContainer(url: url)
        let context = ModelContext(container)
        #expect(try context.fetchCount(FetchDescriptor<IngredientObject>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<PhotoObject>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<DiaryObject>()) == 1)
        let row = try #require(context.fetch(FetchDescriptor<IngredientObject>()).first)
        #expect(row.amount == "Preserve amount")
        #expect(row.ingredient?.value == "Salt")
    }

    @Test
    func relocation_preserves_both_populated_stores() throws {
        let directory = try makeDirectory()
        let legacyURL = directory.appendingPathComponent("legacy.store")
        let currentURL = directory.appendingPathComponent("current.store")
        try seedDetachedRows(at: legacyURL)
        try seedDetachedRows(at: currentURL)
        let legacyRows = try detachedGraph(at: legacyURL)
        let currentRows = try detachedGraph(at: currentURL)
        #expect(throws: (any Error).self) {
            try ModelContainerFactory.makeAppContainer(
                legacyURL: legacyURL,
                currentURL: currentURL,
                cloudKitDatabase: .none
            )
        }
        #expect(try detachedGraph(at: legacyURL) == legacyRows)
        #expect(try detachedGraph(at: currentURL) == currentRows)
    }

    @Test(arguments: [false, true])
    func relocation_replaces_empty_destination_and_preserves_graph(historicalDestination: Bool) throws {
        let directory = try makeDirectory()
        let legacyDirectory = directory.appendingPathComponent("legacy")
        let currentDirectory = directory.appendingPathComponent("current")
        try FileManager.default.createDirectory(at: legacyDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: currentDirectory, withIntermediateDirectories: true)
        let legacyURL = legacyDirectory.appendingPathComponent("default.store")
        let currentURL = currentDirectory.appendingPathComponent("default.store")
        try seedDetachedRows(at: legacyURL)
        let original = try detachedGraph(at: legacyURL)
        if historicalDestination {
            _ = try ModelContainer(
                for: .init(versionedSchema: ReleasedSchemaV1.self),
                configurations: .init(url: currentURL, cloudKitDatabase: .none)
            )
        } else {
            _ = try ModelContainerFactory.makeModelContainer(url: currentURL)
        }
        _ = try ModelContainerFactory.makeAppContainer(
            legacyURL: legacyURL,
            currentURL: currentURL,
            cloudKitDatabase: .none
        )
        #expect(try detachedGraph(at: currentURL) == original)
        #expect(!FileManager.default.fileExists(atPath: legacyURL.path))
    }

    private func detachedGraph(at url: URL) throws -> [String] {
        let container = try ModelContainerFactory.makeReadOnlyContainer(url: url)
        let context = ModelContext(container)
        let ingredients = try context.fetch(FetchDescriptor<IngredientObject>())
        let photos = try context.fetch(FetchDescriptor<PhotoObject>())
        let meals = try context.fetch(FetchDescriptor<DiaryObject>())
        #expect(ingredients.count == 1 && photos.count == 1 && meals.count == 1)
        let ingredientRow = try #require(ingredients.first)
        let photoRow = try #require(photos.first)
        let mealRow = try #require(meals.first)
        let ingredient = try #require(ingredientRow.ingredient)
        let photo = try #require(photoRow.photo)
        let recipe = try #require(mealRow.recipe)
        #expect(ingredientRow.recipe == nil && photoRow.recipe == nil && mealRow.diary == nil)
        #expect(ingredient.value == "Salt" && ingredientRow.amount == "Preserve amount")
        #expect(photo.data == Data([1]) && photo.sourceID == PhotoSource.photosPicker.rawValue)
        #expect(recipe.name == "Recipe" && recipe.servingSize == 2 && recipe.cookingTime == 3)
        #expect(mealRow.type == .dinner && mealRow.order == 1 && photoRow.order == 1 && ingredientRow.order == 1)
        return try [
            ingredientRow.persistentModelID, photoRow.persistentModelID, mealRow.persistentModelID,
            ingredient.persistentModelID, photo.persistentModelID, recipe.persistentModelID
        ].map(PersistentModelStableIdentifierCodec.encode)
    }

    private func openApp(at url: URL) throws {
        _ = try ModelContainerFactory.makeAppContainer(
            legacyURL: url,
            currentURL: url,
            cloudKitDatabase: .none
        )
    }

    private func makeDirectory() throws -> URL {
        try persistentTestDirectory(fileManager: .default)
    }

    private func seedDetachedRows(at url: URL) throws {
        let container = try ModelContainerFactory.makeModelContainer(url: url)
        let context = ModelContext(container)
        _ = try IngredientObject.create(context: context, ingredient: "Salt", amount: "Preserve amount", order: 1)
        _ = try PhotoObject.create(context: context, photoData: .init(data: Data([1]), source: .photosPicker), order: 1)
        let recipe = Recipe.create(
            context: context,
            content: .init(
                name: "Recipe",
                photos: [],
                servingSize: 2,
                cookingTime: 3,
                ingredients: [],
                steps: [],
                categories: [],
                note: ""
            )
        )
        _ = DiaryObject.create(context: context, recipe: recipe, type: .dinner, order: 1)
        try context.save()
    }
}
