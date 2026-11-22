import Foundation

// Keep each recipe and its full localization keys together.
// swiftlint:disable function_body_length line_length
extension SampleRecipeID {
    static func makeVegetableSoup(locale: Locale?) -> SampleRecipeDefinition {
        let servingSize = 4
        let cookingTime = 40
        return .init(
            name: SampleDataStrings.localized("Vegetable Soup", locale: locale),
            photoAssets: [.vegetableSoup1, .vegetableSoup2],
            servingSize: servingSize,
            cookingTime: cookingTime,
            ingredients: [
                .init(
                    ingredient: SampleDataStrings.localized("Carrots", locale: locale),
                    amount: "3"
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Potatoes", locale: locale),
                    amount: "2"
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Celery", locale: locale),
                    amount: SampleDataStrings.localized("2 stalks", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Onion", locale: locale),
                    amount: "1"
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Garlic", locale: locale),
                    amount: SampleDataStrings.localized("2 cloves", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Vegetable broth", locale: locale),
                    amount: SampleDataStrings.localized("6 cups", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Tomatoes", locale: locale),
                    amount: "2"
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Salt", locale: locale),
                    amount: SampleDataStrings.localized("to taste", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Black pepper", locale: locale),
                    amount: SampleDataStrings.localized("to taste", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Olive oil", locale: locale),
                    amount: SampleDataStrings.localized("2 tbsp", locale: locale)
                )
            ],
            steps: [
                SampleDataStrings.localized("Chop the carrots, potatoes, celery, onion, and tomatoes.", locale: locale),
                SampleDataStrings.localized("Heat the oil in a large pot over medium heat.", locale: locale),
                SampleDataStrings.localized("Add the chopped onions and garlic, and sauté until golden brown.", locale: locale),
                SampleDataStrings.localized("Add the carrots, potatoes, and celery, and cook for another 5 minutes.", locale: locale),
                SampleDataStrings.localized("Pour in the vegetable broth and bring to a boil.", locale: locale),
                SampleDataStrings.localized("Reduce the heat and simmer for 20 minutes, until the vegetables are tender.", locale: locale),
                SampleDataStrings.localized("Season with salt and pepper to taste.", locale: locale),
                SampleDataStrings.localized("Serve hot with a sprinkle of fresh herbs.", locale: locale)
            ],
            categories: [
                SampleDataStrings.localized("Healthy", locale: locale)
            ],
            note: SampleDataStrings.localized("You can add any vegetables you have on hand.", locale: locale)
        )
    }
}

// swiftlint:enable function_body_length line_length
