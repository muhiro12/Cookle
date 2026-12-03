@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct RecipeBrowseCriteriaTests {
    @Test
    func browse_withAlphabeticalSort_ordersAscendingAndDescending() throws {
        let context = makeTestContext()
        let carrotSoup = try makeRecipe(
            context: context,
            name: "Carrot Soup"
        )
        let bananaBread = try makeRecipe(
            context: context,
            name: "Banana Bread"
        )
        let applePie = try makeRecipe(
            context: context,
            name: "Apple Pie"
        )

        let recipes = [
            carrotSoup,
            bananaBread,
            applePie
        ]

        let ascending = RecipeService.browse(
            recipes,
            sortMode: .alphabetical,
            isAscending: true
        )
        let descending = RecipeService.browse(
            recipes,
            sortMode: .alphabetical,
            isAscending: false
        )

        #expect(ascending.map(\.name) == ["Apple Pie", "Banana Bread", "Carrot Soup"])
        #expect(descending.map(\.name) == ["Carrot Soup", "Banana Bread", "Apple Pie"])
    }

    @Test
    func browse_withRecentlyCreatedSort_ordersAscendingAndDescending() throws {
        let context = makeTestContext()
        let first = try makeRecipe(
            context: context,
            name: "First"
        )
        Thread.sleep(forTimeInterval: 0.001)
        let second = try makeRecipe(
            context: context,
            name: "Second"
        )
        Thread.sleep(forTimeInterval: 0.001)
        let third = try makeRecipe(
            context: context,
            name: "Third"
        )

        let recipes = [
            second,
            third,
            first
        ]

        let ascending = RecipeService.browse(
            recipes,
            sortMode: .recentlyCreated,
            isAscending: true
        )
        let descending = RecipeService.browse(
            recipes,
            sortMode: .recentlyCreated,
            isAscending: false
        )

        #expect(ascending.map(\.name) == ["First", "Second", "Third"])
        #expect(descending.map(\.name) == ["Third", "Second", "First"])
    }

    @Test
    func browse_withMadeCountSort_ordersAscendingAndDescending() throws {
        let context = makeTestContext()
        let once = try makeRecipe(
            context: context,
            name: "Once"
        )
        let twice = try makeRecipe(
            context: context,
            name: "Twice"
        )
        let thrice = try makeRecipe(
            context: context,
            name: "Thrice"
        )

        [
            (once, 1),
            (twice, 2),
            (thrice, 3)
        ].forEach { recipe, count in
            attachDiaryObjects(
                to: recipe,
                count: count,
                context: context
            )
        }

        let recipes = [
            twice,
            thrice,
            once
        ]

        let ascending = RecipeService.browse(
            recipes,
            sortMode: .madeCount,
            isAscending: true
        )
        let descending = RecipeService.browse(
            recipes,
            sortMode: .madeCount,
            isAscending: false
        )

        #expect(ascending.map(\.name) == ["Once", "Twice", "Thrice"])
        #expect(descending.map(\.name) == ["Thrice", "Twice", "Once"])
    }

    @Test
    func views_sort_independently_of_creation_and_editing() throws {
        let context = makeTestContext()
        let soup = try makeRecipe(context: context, name: "Soup")
        let rice = try makeRecipe(context: context, name: "Rice")
        let salad = try makeRecipe(context: context, name: "Salad")
        let recipes = [soup, rice, salad]
        let originalModification = soup.modifiedTimestamp
        #expect(soup.viewCount == 0)
        #expect(soup.lastViewedTimestamp == soup.createdTimestamp)
        soup.recordView(at: .distantPast)
        soup.recordView(at: .distantPast)
        rice.recordView(at: .now)
        #expect(soup.viewCount == 2)
        #expect(soup.modifiedTimestamp == originalModification)
        #expect(soup.lastViewedTimestamp == .distantPast)

        func names(_ mode: RecipeBrowseSortMode, ascending: Bool) -> [String] {
            RecipeService.browse(recipes, sortMode: mode, isAscending: ascending).map(\.name)
        }
        #expect(names(.viewCount, ascending: true) == ["Salad", "Rice", "Soup"])
        #expect(names(.viewCount, ascending: false) == ["Soup", "Rice", "Salad"])
        #expect(names(.recentlyViewed, ascending: true) == ["Soup", "Rice", "Salad"])
        #expect(names(.recentlyViewed, ascending: false) == ["Rice", "Soup", "Salad"])
    }

    @Test
    func search_withCriteria_usesCanonicalAnyTextMatchesSemantics() throws {
        let context = makeTestContext()
        let breakfast = try Category.create(
            context: context,
            value: "Breakfast"
        )
        _ = try makeRecipe(
            context: context,
            name: "Apple Pie",
            ingredients: ["Flour"]
        )
        _ = try makeRecipe(
            context: context,
            name: "Soup",
            ingredients: ["Apple"]
        )
        _ = try makeRecipe(
            context: context,
            name: "Toast",
            categories: [breakfast]
        )

        let ingredientMatches = try RecipeService.search(
            context: context,
            criteria: .init(
                searchText: "Apple",
                sortMode: .alphabetical,
                isAscending: true
            )
        )
        let categoryMatches = try RecipeService.search(
            context: context,
            criteria: .init(
                searchText: "Breakfast",
                sortMode: .alphabetical,
                isAscending: true
            )
        )

        #expect(ingredientMatches.map(\.name) == ["Apple Pie", "Soup"])
        #expect(categoryMatches.map(\.name) == ["Toast"])
    }

    @Test
    func shortQueriesMatchWholeTagsAndLongerQueriesMatchPartsOfTags() throws {
        let context = makeTestContext()
        _ = try makeRecipe(
            context: context,
            name: "Soup",
            categories: [try Category.create(context: context, value: "朝食")],
            ingredients: ["豆腐"]
        )
        _ = try makeRecipe(
            context: context,
            name: "Stew",
            categories: [try Category.create(context: context, value: "朝食用メニュー")],
            ingredients: ["豆腐干絲"]
        )

        func matches(_ text: String) throws -> [String] {
            try RecipeOperations.search(context: context, text: text).map(\.name)
        }

        #expect(try matches("豆腐") == ["Soup"])
        #expect(try matches("朝食") == ["Soup"])
        #expect(try matches("豆腐干") == ["Stew"])
        #expect(try matches("朝食用") == ["Stew"])
        #expect(try matches("oup") == ["Soup"])
    }
}

private extension RecipeBrowseCriteriaTests {
    enum TestValues {
        static let cookingTimeMinutes = 10
    }

    func makeRecipe(
        context: ModelContext,
        name: String,
        categories: [CookleLibrary.Category] = [],
        ingredients: [String] = []
    ) throws -> Recipe {
        let ingredientObjects = try ingredients.enumerated().map { index, ingredient in
            try IngredientObject.create(
                context: context,
                ingredient: ingredient,
                amount: "",
                order: index + 1
            )
        }

        return Recipe.create(
            context: context,
            content: .init(
                name: name,
                photos: [],
                servingSize: 1,
                cookingTime: TestValues.cookingTimeMinutes,
                ingredients: ingredientObjects,
                steps: [],
                categories: categories,
                note: ""
            )
        )
    }

    func attachDiaryObjects(
        to recipe: Recipe,
        count: Int,
        context: ModelContext
    ) {
        let objects = (0..<count).map { index in
            DiaryObject.create(
                context: context,
                recipe: recipe,
                type: .breakfast,
                order: index + 1
            )
        }

        _ = Diary.create(
            context: context,
            content: .init(
                date: .now,
                objects: objects,
                note: ""
            )
        )
    }
}
