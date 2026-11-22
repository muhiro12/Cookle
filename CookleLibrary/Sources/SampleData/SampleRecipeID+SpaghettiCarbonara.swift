import Foundation

// Keep each recipe and its full localization keys together.
// swiftlint:disable function_body_length line_length
extension SampleRecipeID {
    static func makeSpaghettiCarbonara(profile: CookleSampleProfile, locale: Locale?) -> SampleRecipeDefinition {
        let servingSize = 2
        let cookingTime = 30
        var definition = SampleRecipeDefinition(
            name: SampleDataStrings.localized("Spaghetti Carbonara", locale: locale),
            photoAssets: [.spaghettiCarbonara1, .spaghettiCarbonara2],
            servingSize: servingSize,
            cookingTime: cookingTime,
            ingredients: [
                .init(
                    ingredient: SampleDataStrings.localized("Spaghetti", locale: locale),
                    amount: SampleDataStrings.localized("200g", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Eggs", locale: locale),
                    amount: "2"
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Parmesan cheese", locale: locale),
                    amount: SampleDataStrings.localized("50g", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Pancetta", locale: locale),
                    amount: SampleDataStrings.localized("100g", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Black pepper", locale: locale),
                    amount: SampleDataStrings.localized("to taste", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Salt", locale: locale),
                    amount: SampleDataStrings.localized("to taste", locale: locale)
                )
            ],
            steps: [
                SampleDataStrings.localized("Boil water in a large pot and add salt.", locale: locale),
                SampleDataStrings.localized("Cook the spaghetti until al dente.", locale: locale),
                SampleDataStrings.localized("In a separate pan, cook the pancetta until crispy.", locale: locale),
                SampleDataStrings.localized("Beat the eggs in a bowl and mix with grated Parmesan cheese.", locale: locale),
                SampleDataStrings.localized("Drain the spaghetti and mix with pancetta and the egg mixture.", locale: locale),
                SampleDataStrings.localized("Season with black pepper and serve immediately.", locale: locale)
            ],
            categories: [
                SampleDataStrings.localized("Italian", locale: locale)
            ],
            note: SampleDataStrings.localized("Use freshly grated Parmesan for the best flavor.", locale: locale)
        )
        if profile == .longText {
            let longStep = SampleDataStrings.localized("Long Carbonara Cooking Step", locale: locale)
            definition.steps.replaceSubrange(...1, with: [longStep])
            definition.note = ([definition.note] + definition.steps).joined(separator: "\n\n")
        }
        return definition
    }
}

// swiftlint:enable function_body_length line_length
