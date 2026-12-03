@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct RecordsImportMatchingTests {
    typealias Store = CookleDataImportTestStore

    @Test
    func source_recipes_that_only_differ_by_photo_keep_distinct_diary_targets() throws {
        let source = Store()
        let soup = try source.recipe("Soup", photos: [Store.photo("one")])
        let other = try source.recipe("Soup", photos: [Store.photo("two")])
        source.diary(day: 1, meals: [.init(recipe: soup, type: .lunch), .init(recipe: other, type: .dinner)])
        try source.context.save()
        let archive = try CookleDataArchiveService.makeArchive(context: source.context, includingPhotoData: false)
        let target = Store()
        let original = try target.recipe("Soup", photos: [Store.photo("destination")])
        try target.context.save()
        let review = try target.review(of: archive)
        #expect(review.unchangedRecipeCount == 0)
        #expect(review.recipeConflicts.count == 2)
        _ = try DataMaintenanceOperations.importArchive(
            archive,
            review: review,
            selections: .updatingMatchingData(for: review),
            context: target.context
        )
        let diary = try #require(try target.context.fetch(.diaries(.all)).first)
        let recipeIDs = Set((diary.objects ?? []).compactMap { $0.recipe?.persistentModelID })
        #expect(recipeIDs.count == 2)
        #expect(recipeIDs.contains(original.persistentModelID))
        #expect(original.orderedPhotos.map(\.data) == [Data("destination".utf8)])
    }

    @Test
    func flattened_only_photos_are_reviewed_exported_and_preserved() throws {
        let directory = try persistentTestDirectory(fileManager: .default)
        let url = directory.appendingPathComponent("default.store")
        try seedFlattenedPhoto(at: url)
        let container = try ModelContainerFactory.makeModelContainer(url: url)
        let target = Store(context: container.mainContext)
        let full = try target.archive()
        #expect(full.recipes.first?.photos.count == 1)
        #expect(try target.review(of: full).unchangedRecipeCount == 1)
        let omitted = try CookleDataArchiveService.makeArchive(context: target.context, includingPhotoData: false)
        #expect(omitted.recipes.first?.photos.first?.order == 1)

        let source = Store()
        try source.recipe("Soup", note: "Updated")
        try source.context.save()
        let incoming = try CookleDataArchiveService.makeArchive(context: source.context, includingPhotoData: false)
        let review = try target.review(of: incoming)
        #expect(review.recipeConflicts.first?.candidates.first?.recipe.photos.first?.data == Data("legacy".utf8))
        _ = try DataMaintenanceOperations.importArchive(
            incoming,
            review: review,
            selections: .updatingMatchingData(for: review),
            context: target.context
        )
        let reopened = ModelContext(container)
        let recipe = try #require(try reopened.fetch(.recipes(.all)).first)
        #expect(recipe.note == "Updated")
        #expect(recipe.orderedPhotos.map(\.data) == [Data("legacy".utf8)])
    }

    private func seedFlattenedPhoto(at url: URL) throws {
        let container = try ModelContainer(
            for: Schema(ReleasedSchemaV0.models),
            configurations: .init(url: url, cloudKitDatabase: .none)
        )
        let context = ModelContext(container)
        let recipe = ReleasedSchemaV0.Recipe()
        context.insert(recipe)
        recipe.name = "Soup"
        let photo = ReleasedSchemaV0.Photo()
        photo.data = Data("legacy".utf8)
        recipe.photos = [photo]
        try context.save()
    }
}
