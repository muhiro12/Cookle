@testable import CookleLibrary
import SwiftData
import Testing

@MainActor
struct TagMergeServiceTests {
    let context: ModelContext = makeTestContext()

    @Test
    func mergeDuplicates_is_a_no_op_once_the_duplicates_are_gone() throws {
        let parent = Ingredient.restore(
            context: context,
            value: "Eggs",
            createdTimestamp: .now,
            modifiedTimestamp: .now
        )
        let child = Ingredient.restore(
            context: context,
            value: " eggs ",
            createdTimestamp: .now,
            modifiedTimestamp: .now
        )
        makeRecipe(
            name: "Omelette",
            ingredients: [
                makeIngredientObject(ingredient: parent, amount: "1"),
                makeIngredientObject(ingredient: child, amount: "2")
            ]
        )

        _ = try TagService.mergeDuplicatesWithOutcome(
            context: context,
            keeping: parent
        )
        try context.save()

        // Re-running against an already merged tag must not delete the survivor
        // or disturb the rows that were reassigned to it.
        _ = try TagService.mergeDuplicatesWithOutcome(
            context: context,
            keeping: parent
        )
        try context.save()

        let ingredients = try context.fetch(.ingredients(.all))
        let objects = try context.fetch(FetchDescriptor<IngredientObject>())

        #expect(ingredients.map(\.value) == ["Eggs"])
        #expect(objects.count == 2)
        #expect(objects.allSatisfy { $0.ingredient === parent })
    }

    @Test
    func mergeDuplicates_tolerates_a_duplicate_that_was_already_deleted() throws {
        let parent = Ingredient.restore(
            context: context,
            value: "Eggs",
            createdTimestamp: .now,
            modifiedTimestamp: .now
        )
        let child = Ingredient.restore(
            context: context,
            value: " eggs ",
            createdTimestamp: .now,
            modifiedTimestamp: .now
        )
        makeRecipe(
            name: "Omelette",
            ingredients: [
                makeIngredientObject(ingredient: parent, amount: "1")
            ]
        )
        try context.save()

        // Another editor, or a sync, removed the duplicate before the merge ran.
        context.delete(child)
        try context.save()

        _ = try TagService.mergeDuplicatesWithOutcome(
            context: context,
            keeping: parent
        )
        try context.save()

        let ingredients = try context.fetch(.ingredients(.all))
        let objects = try context.fetch(FetchDescriptor<IngredientObject>())

        #expect(ingredients.map(\.value) == ["Eggs"])
        #expect(objects.count == 1)
        #expect(objects.allSatisfy { $0.ingredient === parent })
    }
}

private extension TagMergeServiceTests {
    enum TestValues {
        static let servingSize = 1
        static let cookingTimeMinutes = 10
        static let firstOrder = 1
    }

    func makeIngredientObject(
        ingredient: Ingredient,
        amount: String
    ) -> IngredientObject {
        IngredientObject.restore(
            context: context,
            ingredient: ingredient,
            amount: amount,
            order: TestValues.firstOrder,
            timestamps: .init(
                created: .now,
                modified: .now
            )
        )
    }

    @discardableResult
    func makeRecipe(
        name: String,
        ingredients: [IngredientObject]
    ) -> Recipe {
        Recipe.create(
            context: context,
            content: .init(
                name: name,
                photos: [],
                servingSize: TestValues.servingSize,
                cookingTime: TestValues.cookingTimeMinutes,
                ingredients: ingredients,
                steps: [],
                categories: [],
                note: ""
            )
        )
    }
}
