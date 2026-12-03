import SwiftData

extension CookleDataArchiveService {
    static func ingredientRecords(
        _ ingredients: [Ingredient],
        identifiers: [PersistentIdentifier: String]
    ) throws -> [CookleDataArchive.IngredientRecord] {
        try ingredients.map { ingredient in
            let id = try identifier(
                for: ingredient,
                in: identifiers
            )
            return .init(
                id: id,
                value: ingredient.value,
                createdTimestamp: ingredient.createdTimestamp,
                modifiedTimestamp: ingredient.modifiedTimestamp
            )
        }
    }

    static func categoryRecords(
        _ categories: [Category],
        identifiers: [PersistentIdentifier: String]
    ) throws -> [CookleDataArchive.CategoryRecord] {
        try categories.map { category in
            let id = try identifier(
                for: category,
                in: identifiers
            )
            return .init(
                id: id,
                value: category.value,
                createdTimestamp: category.createdTimestamp,
                modifiedTimestamp: category.modifiedTimestamp
            )
        }
    }

    static func photoRecords(
        _ photos: [Photo],
        identifiers: [PersistentIdentifier: String]
    ) throws -> [CookleDataArchive.PhotoRecord] {
        try photos.map { photo in
            let id = try identifier(
                for: photo,
                in: identifiers
            )
            return .init(
                id: id,
                data: photo.data,
                sourceID: photo.sourceID,
                createdTimestamp: photo.createdTimestamp,
                modifiedTimestamp: photo.modifiedTimestamp
            )
        }
    }

    static func recipeRecords(
        _ recipes: [Recipe],
        recipeIDs: [PersistentIdentifier: String],
        photoIDs: [PersistentIdentifier: String],
        ingredientIDs: [PersistentIdentifier: String],
        categoryIDs: [PersistentIdentifier: String]
    ) throws -> [CookleDataArchive.RecipeRecord] {
        try recipes.map { recipe in
            let id = try identifier(
                for: recipe,
                in: recipeIDs
            )
            return .init(
                id: id,
                name: recipe.name,
                photos: try recipePhotoRecords(
                    recipe,
                    photoIDs: photoIDs
                ),
                servingSize: recipe.servingSize,
                cookingTime: recipe.cookingTime,
                ingredients: try recipeIngredientRecords(
                    (recipe.ingredientObjects ?? []).sorted(),
                    ingredientIDs: ingredientIDs
                ),
                steps: recipe.steps,
                categoryIDs: try (recipe.categories ?? []).map { category in
                    try identifier(
                        for: category,
                        in: categoryIDs
                    )
                },
                note: recipe.note,
                createdTimestamp: recipe.createdTimestamp,
                modifiedTimestamp: recipe.modifiedTimestamp,
                viewCount: recipe.viewCount,
                lastViewedTimestamp: recipe.viewCount == .zero ? recipe.createdTimestamp : recipe.lastViewedTimestamp
            )
        }
    }

    static func recipePhotoRecords(
        _ recipe: Recipe,
        photoIDs: [PersistentIdentifier: String]
    ) throws -> [CookleDataArchive.RecipePhotoRecord] {
        let rows = recipe.orderedPhotoObjects
        if rows.isEmpty {
            return try (recipe.photos ?? []).enumerated().map { index, photo in
                let photoID = try identifier(for: photo, in: photoIDs)
                return .init(
                    photoID: photoID,
                    order: index + 1,
                    createdTimestamp: photo.createdTimestamp,
                    modifiedTimestamp: photo.modifiedTimestamp
                )
            }
        }
        return try rows.map { object in
            let photoID = try identifier(for: object.photo, in: photoIDs)
            return .init(
                photoID: photoID,
                order: object.order,
                createdTimestamp: object.createdTimestamp,
                modifiedTimestamp: object.modifiedTimestamp
            )
        }
    }

    static func recipeIngredientRecords(
        _ ingredientObjects: [IngredientObject],
        ingredientIDs: [PersistentIdentifier: String]
    ) throws -> [CookleDataArchive.RecipeIngredientRecord] {
        try ingredientObjects.map { object in
            let ingredientID = try identifier(for: object.ingredient, in: ingredientIDs)
            return .init(
                ingredientID: ingredientID,
                amount: object.amount,
                order: object.order,
                createdTimestamp: object.createdTimestamp,
                modifiedTimestamp: object.modifiedTimestamp
            )
        }
    }

    static func diaryRecords(
        _ diaries: [Diary],
        identifiers: [PersistentIdentifier: String],
        recipeIDs: [PersistentIdentifier: String]
    ) throws -> [CookleDataArchive.DiaryRecord] {
        try diaries.map { diary in
            let id = try identifier(
                for: diary,
                in: identifiers
            )
            return .init(
                id: id,
                date: diary.date,
                objects: try diaryObjectRecords(
                    (diary.objects ?? []).sorted(),
                    recipeIDs: recipeIDs
                ),
                note: diary.note,
                createdTimestamp: diary.createdTimestamp,
                modifiedTimestamp: diary.modifiedTimestamp
            )
        }
    }

    static func diaryObjectRecords(
        _ objects: [DiaryObject],
        recipeIDs: [PersistentIdentifier: String]
    ) throws -> [CookleDataArchive.DiaryObjectRecord] {
        try objects.map { object in
            let recipeID = try identifier(for: object.recipe, in: recipeIDs)
            guard let type = object.type else {
                throw CookleDataImportError.incompleteCurrentLibrary
            }
            return .init(
                recipeID: recipeID,
                type: type,
                order: object.order,
                createdTimestamp: object.createdTimestamp,
                modifiedTimestamp: object.modifiedTimestamp
            )
        }
    }
}
