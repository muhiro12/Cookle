import Foundation

// Keep each recipe and its full localization keys together.
// swiftlint:disable line_length
extension SampleRecipeID {
    static func makePancakes(locale: Locale?) -> SampleRecipeDefinition {
        let servingSize = 4
        let cookingTime = 20
        return .init(
            name: SampleDataStrings.localized("Pancakes", locale: locale),
            photoAssets: [.pancakes1, .pancakes2],
            servingSize: servingSize,
            cookingTime: cookingTime,
            ingredients: [
                .init(
                    ingredient: SampleDataStrings.localized("All-purpose flour", locale: locale),
                    amount: SampleDataStrings.localized("1 cup", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Milk", locale: locale),
                    amount: SampleDataStrings.localized("1 cup", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Egg", locale: locale),
                    amount: "1"
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Baking powder", locale: locale),
                    amount: SampleDataStrings.localized("2 tsp", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Salt", locale: locale),
                    amount: SampleDataStrings.localized("1/4 tsp", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Sugar", locale: locale),
                    amount: SampleDataStrings.localized("1 tbsp", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Butter", locale: locale),
                    amount: SampleDataStrings.localized("2 tbsp", locale: locale)
                )
            ],
            steps: [
                SampleDataStrings.localized("In a large bowl, mix together the flour, baking powder, salt, and sugar.", locale: locale),
                SampleDataStrings.localized("Make a well in the center and pour in the milk, egg, and melted butter.", locale: locale),
                SampleDataStrings.localized("Mix until smooth.", locale: locale),
                SampleDataStrings.localized("Heat a lightly oiled griddle or frying pan over medium-high heat.", locale: locale),
                SampleDataStrings.localized("Pour or scoop the batter onto the griddle, using approximately 1/4 cup for each pancake.", locale: locale),
                SampleDataStrings.localized("Brown on both sides and serve hot.", locale: locale)
            ],
            categories: [
                SampleDataStrings.localized("Breakfast", locale: locale)
            ],
            note: SampleDataStrings.localized("Serve with syrup, butter, and fresh fruits.", locale: locale)
        )
    }
}

// swiftlint:enable line_length
