import Foundation
import SwiftData

/// Inserts records into a known-empty fixture context. The caller owns saving and rollback.
@MainActor
enum CookleSampleSeed {
    struct Reference {
        let date: Date
        let calendar: Calendar
        let locale: Locale?
    }

    struct Records {
        var recipes: [Recipe] = []
        var diaries: [Diary] = []
        var recipesByID: [SampleRecipeID: Recipe] = [:]
    }

    private static let diaryCount = 10
    private static let diaryDayStride = 8
    private static let photoOrderInterval: TimeInterval = 0.1
    private static let additionalRecipeCount = 500

    static func insert(
        profile: CookleSampleProfile,
        context: ModelContext,
        reference: Reference,
        photoData: [SamplePhotoAsset: Data]
    ) throws -> Records {
        guard profile != .empty else {
            return .init()
        }

        // Keep creation and photo recency order consistent with the original fixtures.
        let creationOrder: [SampleRecipeID] = [
            .pancakes, .chickenStirFry, .vegetableSoup, .spaghettiCarbonara, .beefStew
        ]
        var recipesByID = [SampleRecipeID: Recipe]()
        for (index, id) in creationOrder.enumerated() {
            let timestamp = reference.date.addingTimeInterval(TimeInterval(index - creationOrder.count))
            recipesByID[id] = try insertRecipe(
                id.definition(profile: profile, locale: reference.locale),
                context: context,
                timestamp: timestamp,
                photoData: photoData
            )
        }

        var recipes = SampleRecipeID.allCases.compactMap { recipesByID[$0] }
        if profile == .largeLibrary {
            recipes += insertLargeLibrary(templates: recipes, context: context, baseDate: reference.date)
        }
        return .init(
            recipes: recipes,
            diaries: insertDiaries(context: context, reference: reference, recipesByID: recipesByID),
            recipesByID: recipesByID
        )
    }

    private static func insertLargeLibrary(
        templates: [Recipe],
        context: ModelContext,
        baseDate: Date
    ) -> [Recipe] {
        let contents = templates.map(\.content)
        return (1...additionalRecipeCount).map { index in
            let template = contents[(index - 1) % contents.count]
            let timestamp = baseDate.addingTimeInterval(TimeInterval(-contents.count - index))
            let timestamps = PersistentTimestamps(created: timestamp, modified: timestamp)
            let ingredients = template.ingredients.compactMap { row in
                row.ingredient.map { ingredient in
                    IngredientObject.restore(
                        context: context,
                        ingredient: ingredient,
                        amount: row.amount,
                        order: row.order,
                        timestamps: timestamps
                    )
                }
            }
            return Recipe.restore(
                context: context,
                content: .init(
                    name: "\(template.name) \(String(format: "%03d", index))",
                    servingSize: template.servingSize,
                    cookingTime: template.cookingTime,
                    ingredients: ingredients,
                    steps: template.steps,
                    categories: template.categories,
                    note: template.note
                ),
                timestamps: timestamps
            )
        }
    }

    private static func insertDiaries(
        context: ModelContext,
        reference: Reference,
        recipesByID: [SampleRecipeID: Recipe]
    ) -> [Diary] {
        let meals: [(DiaryObjectType, [SampleRecipeID])] = [
            (.breakfast, [.pancakes]),
            (.lunch, [.chickenStirFry, .vegetableSoup]),
            (.dinner, [.spaghettiCarbonara, .beefStew])
        ]
        let note = SampleDataStrings.localized("Preview Diary Note", locale: reference.locale)
        return (0..<diaryCount).compactMap { index -> Diary? in
            guard let date = reference.calendar.date(
                byAdding: .day,
                value: -diaryDayStride * index,
                to: reference.date
            ) else {
                return nil
            }
            let timestamps = PersistentTimestamps(created: date, modified: date)
            let objects = meals.flatMap { type, identifiers in
                identifiers.enumerated().compactMap { offset, id in
                    recipesByID[id].map { recipe in
                        DiaryObject.restore(
                            context: context,
                            recipe: recipe,
                            type: type,
                            order: offset + 1,
                            timestamps: timestamps
                        )
                    }
                }
            }
            return Diary.restore(
                context: context,
                content: .init(date: date, objects: objects, note: note),
                timestamps: timestamps
            )
        }
    }

    private static func insertRecipe(
        _ definition: SampleRecipeDefinition,
        context: ModelContext,
        timestamp: Date,
        photoData: [SamplePhotoAsset: Data]
    ) throws -> Recipe {
        let photos = definition.photoAssets.enumerated().compactMap { offset, asset -> PhotoObject? in
            guard let data = photoData[asset], !data.isEmpty else {
                return nil
            }
            let photoDate = timestamp.addingTimeInterval(TimeInterval(offset) * photoOrderInterval)
            let source: PhotoSource = offset == .zero ? .photosPicker : .imagePlayground
            let photo = Photo.restore(
                context: context,
                data: data,
                sourceID: source.rawValue,
                createdTimestamp: photoDate,
                modifiedTimestamp: photoDate
            )
            return .restore(
                context: context,
                photo: photo,
                order: offset + 1,
                createdTimestamp: photoDate,
                modifiedTimestamp: photoDate
            )
        }
        let ingredients = try definition.ingredients.enumerated().map { offset, item in
            try IngredientObject.create(
                context: context,
                ingredient: item.ingredient,
                amount: item.amount,
                order: offset + 1
            )
        }
        let categories = try definition.categories.map { value in
            try Category.create(context: context, value: value)
        }
        return .restore(
            context: context,
            content: .init(
                name: definition.name,
                photos: photos,
                servingSize: definition.servingSize,
                cookingTime: definition.cookingTime,
                ingredients: ingredients,
                steps: definition.steps,
                categories: categories,
                note: definition.note
            ),
            timestamps: .init(created: timestamp, modified: timestamp)
        )
    }
}
