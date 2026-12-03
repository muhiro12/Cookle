@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct IncompleteExportTests {
    enum MissingLink: CaseIterable {
        case ingredient
        case owner
        case photo
        case mealType
    }

    @Test(arguments: MissingLink.allCases)
    func incomplete_rows_survive_refused_exports_and_replacement(_ link: MissingLink) async throws {
        let directory = try persistentTestDirectory(fileManager: .default)
        let url = directory.appendingPathComponent("default.store")
        try seedIncompleteRow(link, at: url)
        let container = try ModelContainerFactory.makeModelContainer(url: url)
        let context = container.mainContext
        let source = CookleDataImportTestStore()
        try source.recipe("New Recipe")
        let incoming = try source.archive()

        for includesPhotos in [true, false] {
            await #expect(throws: CookleDataImportError.incompleteCurrentLibrary) {
                try await DataMaintenanceOperations.archivePackage(from: context, includingPhotoData: includesPhotos)
            }
        }
        #expect(throws: CookleDataImportError.incompleteCurrentLibrary) {
            try DataMaintenanceOperations.replacementReview(for: incoming, context: context)
        }
        #expect(throws: CookleDataImportError.incompleteCurrentLibrary) {
            try DataMaintenanceOperations.replaceAllData(with: incoming, context: context)
        }
        let reopened = ModelContext(container)
        #expect(try reopened.fetchCount(FetchDescriptor<Recipe>()) == 1)
        switch link {
        case .ingredient, .owner:
            #expect(try reopened.fetch(FetchDescriptor<IngredientObject>()).first?.amount == "1 tbsp")
        case .photo:
            #expect(try reopened.fetchCount(FetchDescriptor<PhotoObject>()) == 1)
        case .mealType:
            #expect(try reopened.fetchCount(FetchDescriptor<DiaryObject>()) == 1)
        }
        let review = try DataMaintenanceOperations.importReview(for: incoming, context: reopened)
        #expect(review.newRecipeCount == 1)
    }

    @Test
    func an_ownerless_row_added_after_review_invalidates_replacement() throws {
        let source = CookleDataImportTestStore()
        let incoming = try source.archive()
        let target = CookleDataImportTestStore()
        try target.recipe("Current")
        try target.context.save()
        let approval = try DataMaintenanceOperations.replacementReview(for: incoming, context: target.context)
        _ = try IngredientObject.create(context: target.context, ingredient: "Salt", amount: "1 tsp", order: 1)
        try target.context.save()
        #expect(throws: CookleDataImportError.replacementReviewChanged) {
            try DataMaintenanceOperations.replaceAllData(with: incoming, review: approval, context: target.context)
        }
        #expect(try target.count(IngredientObject.self) == 1)
        #expect(try target.recipes(named: "Current").count == 1)
    }

    private func seedIncompleteRow(_ link: MissingLink, at url: URL) throws {
        let container = try ModelContainer(
            for: Schema(ReleasedSchemaV0.models),
            configurations: .init(url: url, cloudKitDatabase: .none)
        )
        let context = container.mainContext
        let recipe = ReleasedSchemaV0.Recipe()
        context.insert(recipe)
        switch link {
        case .ingredient, .owner:
            let row = ReleasedSchemaV0.IngredientObject()
            context.insert(row)
            row.amount = "1 tbsp"
            if link == .ingredient {
                row.recipe = recipe
            } else {
                let ingredient = ReleasedSchemaV0.Ingredient()
                context.insert(ingredient)
                row.ingredient = ingredient
            }
        case .photo:
            let row = ReleasedSchemaV0.PhotoObject()
            context.insert(row)
            row.recipe = recipe
        case .mealType:
            let diary = ReleasedSchemaV0.Diary()
            context.insert(diary)
            let row = ReleasedSchemaV0.DiaryObject()
            context.insert(row)
            row.diary = diary
            row.recipe = recipe
        }
        try context.save()
    }
}
