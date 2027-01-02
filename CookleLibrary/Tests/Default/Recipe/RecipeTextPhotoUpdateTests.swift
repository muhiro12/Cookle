@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct RecipeTextPhotoUpdateTests {
    @Test
    func text_only_update_preserves_photo_relationships_and_assets_after_reopen() throws {
        try withDiskStore { url in
            let context = try makeContext(at: url)
            let recipe = try seedSharedPhotoRecipes(context: context)
            let rowIDs = try stableIdentifiers(of: recipe.orderedPhotoObjects)
            let assetIDs = try stableIdentifiers(of: recipe.orderedPhotos)
            let draft = try makeTextDraft()

            // This is the same input constructor, draft builder, and shared
            // operation used by UpdateRecipeIntent; no photo edit was supplied.
            let editing = try makeContext(at: url)
            let edited = try #require(
                try editing.fetch(.recipes(.all)).first { $0.name == "Curry" }
            )
            _ = try RecipeFormOperations.updateWithOutcome(
                context: editing,
                recipe: edited,
                draft: draft
            )
            try editing.save()

            try verifyPreservedPhotoRelationships(
                context: makeContext(at: url),
                rowIDs: rowIDs,
                assetIDs: assetIDs
            )
        }
    }

    @Test
    func text_only_draft_preserves_photos_edited_before_application() throws {
        try withDiskStore { url in
            let context = try makeContext(at: url)
            let recipe = try makeRecipe(
                context: context,
                name: "Curry",
                photos: [
                    .init(data: Value.generated, source: .imagePlayground),
                    .init(data: Value.picked, source: .photosPicker)
                ]
            )

            // Prepare the text draft before another edit changes the photo
            // order. Applying it must preserve the current rows, not copy a
            // snapshot of the photos in the earlier draft.
            let draft = try makeTextDraft()
            try update(
                context: context,
                recipe: recipe,
                photos: carriedPhotos(of: recipe).reversed()
            )
            let rowIDs = try stableIdentifiers(of: recipe.orderedPhotoObjects)

            let editing = try makeContext(at: url)
            let edited = try #require(try editing.fetch(.recipes(.all)).first)
            _ = try RecipeFormOperations.updateWithOutcome(
                context: editing,
                recipe: edited,
                draft: draft
            )
            try editing.save()

            let reopened = try makeContext(at: url)
            let stored = try #require(try reopened.fetch(.recipes(.all)).first)
            #expect(stored.name == "Renamed")
            #expect(try stableIdentifiers(of: stored.orderedPhotoObjects) == rowIDs)
            #expect(datas(of: stored) == [Value.picked, Value.generated])
            #expect(sources(of: stored) == [.photosPicker, .imagePlayground])
        }
    }

    @Test
    func explicit_empty_photo_selection_still_removes_relationships_after_reopen() throws {
        try withDiskStore { url in
            let context = try makeContext(at: url)
            let recipe = try makeRecipe(
                context: context,
                name: "Curry",
                photos: [.init(data: Value.generated, source: .imagePlayground)]
            )
            let asset = try #require(recipe.orderedPhotos.first)
            let assetID = try PersistentModelStableIdentifierCodec.encode(asset.persistentModelID)

            let editing = try makeContext(at: url)
            let edited = try #require(try editing.fetch(.recipes(.all)).first)
            _ = try RecipeFormOperations.updateWithOutcome(
                context: editing,
                recipe: edited,
                draft: try makeDraft(photos: [], name: "Renamed")
            )
            try editing.save()

            let reopened = try makeContext(at: url)
            let stored = try #require(try reopened.fetch(.recipes(.all)).first)
            #expect(stored.name == "Renamed")
            #expect(stored.orderedPhotoObjects.isEmpty)
            #expect(stored.orderedPhotos.isEmpty)
            #expect((stored.photos ?? []).isEmpty)
            #expect(try reopened.fetchCount(FetchDescriptor<PhotoObject>()) == 0)
            let photo = try #require(try reopened.fetch(FetchDescriptor<Photo>()).first)
            #expect(try PersistentModelStableIdentifierCodec.encode(photo.persistentModelID) == assetID)
            #expect(photo.data == Value.generated)
            #expect(photo.source == .imagePlayground)
        }
    }
}

private extension RecipeTextPhotoUpdateTests {
    enum Value {
        static let generated = Data("generated".utf8)
        static let picked = Data("picked".utf8)
        static let servingSize = "2"
        static let cookingTime = "30"
        static let textServingSize = 4
        static let textCookingTime = 20
    }

    // PersistentIdentifier equality is coordinator-scoped. The canonical codec
    // compares the persisted identity across independently opened containers.
    func stableIdentifiers<Model: PersistentModel>(of models: [Model]) throws -> [String] {
        try models.map { model in
            try PersistentModelStableIdentifierCodec.encode(model.persistentModelID)
        }
    }

    func seedSharedPhotoRecipes(context: ModelContext) throws -> Recipe {
        let recipe = try makeRecipe(
            context: context,
            name: "Curry",
            photos: [
                .init(data: Value.generated, source: .imagePlayground),
                .init(data: Value.picked, source: .photosPicker)
            ]
        )
        _ = try makeRecipe(
            context: context,
            name: "Stew",
            photos: [.init(data: Value.generated, source: .imagePlayground)]
        )
        return recipe
    }

    func verifyPreservedPhotoRelationships(
        context: ModelContext,
        rowIDs: [String],
        assetIDs: [String]
    ) throws {
        let stored = try #require(
            try context.fetch(.recipes(.all)).first { $0.name == "Renamed" }
        )
        #expect(stored.note == "Updated text")
        #expect(try stableIdentifiers(of: stored.orderedPhotoObjects) == rowIDs)
        #expect(try stableIdentifiers(of: stored.orderedPhotos) == assetIDs)
        #expect(orders(of: stored) == Array(1...assetIDs.count))
        #expect(datas(of: stored) == [Value.generated, Value.picked])
        #expect(sources(of: stored) == [.imagePlayground, .photosPicker])
        #expect(try Set(stableIdentifiers(of: stored.photos ?? [])) == Set(assetIDs))
        #expect(try context.fetchCount(FetchDescriptor<PhotoObject>()) == rowIDs.count + 1)
        #expect(try assetCount(context) == assetIDs.count)
        let other = try #require(
            try context.fetch(.recipes(.all)).first { $0.name == "Stew" }
        )
        #expect(try stableIdentifiers(of: other.orderedPhotos) == [assetIDs[0]])
    }

    func makeTextDraft() throws -> RecipeFormDraft {
        try RecipeFormOperations.makeDraft(
            input: .init(
                name: "Renamed",
                servingSize: Value.textServingSize,
                cookingTime: Value.textCookingTime,
                ingredientsText: "Rice: 2 cups",
                stepsText: "Cook",
                categoriesText: "Dinner",
                note: "Updated text"
            )
        )
    }

    func makeDraft(photos: [PhotoData], name: String) throws -> RecipeFormDraft {
        try RecipeFormOperations.makeDraft(
            input: .init(
                name: name,
                photos: photos,
                servingSize: Value.servingSize,
                cookingTime: Value.cookingTime,
                ingredients: [],
                steps: [],
                categories: [],
                note: ""
            )
        )
    }

    func makeRecipe(
        context: ModelContext,
        name: String,
        photos: [PhotoData]
    ) throws -> Recipe {
        let recipe = try RecipeFormOperations.createWithOutcome(
            context: context,
            draft: try makeDraft(photos: photos, name: name)
        ).value
        try context.save()
        return recipe
    }

    func update(
        context: ModelContext,
        recipe: Recipe,
        photos: [PhotoData]
    ) throws {
        _ = try RecipeFormOperations.updateWithOutcome(
            context: context,
            recipe: recipe,
            draft: try makeDraft(photos: photos, name: recipe.name)
        )
        try context.save()
    }

    /// Rebuilds draft input the way the form does, reading each existing
    /// asset's own source rather than assuming one.
    func carriedPhotos(of recipe: Recipe) -> [PhotoData] {
        rows(of: recipe).compactMap { object in
            guard let photo = object.photo else {
                return nil
            }
            return .init(data: photo.data, source: photo.source)
        }
    }

    func rows(of recipe: Recipe) -> [PhotoObject] {
        (recipe.photoObjects ?? []).sorted { $0.order < $1.order }
    }

    func orders(of recipe: Recipe) -> [Int] {
        rows(of: recipe).map(\.order)
    }

    func sources(of recipe: Recipe) -> [PhotoSource] {
        rows(of: recipe).compactMap { $0.photo?.source }
    }

    func datas(of recipe: Recipe) -> [Data] {
        rows(of: recipe).compactMap { $0.photo?.data }
    }

    func assetCount(_ context: ModelContext) throws -> Int {
        try context.fetch(FetchDescriptor<Photo>()).count
    }
}
