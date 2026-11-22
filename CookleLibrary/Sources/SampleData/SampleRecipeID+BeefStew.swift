import Foundation

// Keep each recipe and its full localization keys together.
// swiftlint:disable function_body_length line_length
extension SampleRecipeID {
    static func makeBeefStew(locale: Locale?) -> SampleRecipeDefinition {
        let servingSize = 6
        let cookingTime = 120
        return .init(
            name: SampleDataStrings.localized("Beef Stew", locale: locale),
            photoAssets: [.beefStew1, .beefStew2],
            servingSize: servingSize,
            cookingTime: cookingTime,
            ingredients: [
                .init(
                    ingredient: SampleDataStrings.localized("Beef chuck", locale: locale),
                    amount: SampleDataStrings.localized("1 kg", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Carrots", locale: locale),
                    amount: "3"
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Potatoes", locale: locale),
                    amount: "4"
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Onions", locale: locale),
                    amount: "2"
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Beef broth", locale: locale),
                    amount: SampleDataStrings.localized("4 cups", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Tomato paste", locale: locale),
                    amount: SampleDataStrings.localized("2 tbsp", locale: locale)
                ),
                .init(
                    ingredient: SampleDataStrings.localized("Flour", locale: locale),
                    amount: SampleDataStrings.localized("1/4 cup", locale: locale)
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
                SampleDataStrings.localized("Cut the beef into large chunks and season with salt and pepper.", locale: locale),
                SampleDataStrings.localized("Heat the oil in a large pot over medium-high heat.", locale: locale),
                SampleDataStrings.localized("Brown the beef on all sides, then remove from the pot.", locale: locale),
                SampleDataStrings.localized("Add the chopped onions, carrots, and potatoes to the pot and cook for 5 minutes.", locale: locale),
                SampleDataStrings.localized("Stir in the flour and tomato paste, and cook for another minute.", locale: locale),
                SampleDataStrings.localized("Return the beef to the pot and add the beef broth.", locale: locale),
                SampleDataStrings.localized("Bring to a boil, then reduce the heat and simmer for 2 hours, until the beef is tender.", locale: locale),
                SampleDataStrings.localized("Season with salt and pepper to taste, and serve hot.", locale: locale)
            ],
            categories: [
                SampleDataStrings.localized("Comfort Food", locale: locale)
            ],
            note: SampleDataStrings.localized("This stew is even better the next day.", locale: locale)
        )
    }
}

// swiftlint:enable function_body_length line_length
