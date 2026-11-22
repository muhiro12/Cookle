import Foundation

// Keep each recipe and its full localization keys together.
// swiftlint:disable function_body_length line_length
extension SampleRecipeID {
    static func makeChickenStirFry(locale: Locale?) -> SampleRecipeDefinition {
        let servingSize = 4
        let cookingTime = 20
        return .init(
            name: SampleDataStrings.localized("Chicken Stir Fry", locale: locale),
            photoAssets: [.chickenStirFry1, .chickenStirFry2],
            servingSize: servingSize,
            cookingTime: cookingTime,
            ingredients: [
                .init(
                    ingredient: SampleDataStrings.localized("Chicken breast", locale: locale),
                    amount: SampleDataStrings.localized("500g", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Bell peppers", locale: locale),
                    amount: "2"
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Broccoli", locale: locale),
                    amount: SampleDataStrings.localized("1 head", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Soy sauce", locale: locale),
                    amount: SampleDataStrings.localized("3 tbsp", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Garlic", locale: locale),
                    amount: SampleDataStrings.localized("2 cloves", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Ginger", locale: locale),
                    amount: SampleDataStrings.localized("1 inch", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Vegetable oil", locale: locale),
                    amount: SampleDataStrings.localized("2 tbsp", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Cornstarch", locale: locale),
                    amount: SampleDataStrings.localized("1 tbsp", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Water", locale: locale),
                    amount: SampleDataStrings.localized("1/2 cup", locale: locale)
                )
            ],
            steps: [
                SampleDataStrings.localized("Cut the chicken into bite-sized pieces.", locale: locale),
                SampleDataStrings.localized("Chop the bell peppers and broccoli into small pieces.", locale: locale),
                SampleDataStrings.localized("Heat the oil in a large skillet over medium-high heat.", locale: locale),
                SampleDataStrings.localized("Add the chicken and cook until browned.", locale: locale),
                SampleDataStrings.localized("Add the garlic and ginger, and cook for another minute.", locale: locale),
                SampleDataStrings.localized("Add the bell peppers and broccoli, and cook until tender.", locale: locale),
                SampleDataStrings.localized("Mix the soy sauce, cornstarch, and water in a small bowl.", locale: locale),
                SampleDataStrings.localized("Pour the sauce over the chicken and vegetables, and cook until thickened.", locale: locale),
                SampleDataStrings.localized("Serve hot with rice.", locale: locale)
            ],
            categories: [
                SampleDataStrings.localized("Asian", locale: locale)
            ],
            note: SampleDataStrings.localized("You can use any vegetables you like for this stir fry.", locale: locale)
        )
    }
}

// swiftlint:enable function_body_length line_length
