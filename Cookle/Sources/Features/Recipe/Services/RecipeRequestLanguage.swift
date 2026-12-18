import Foundation
import NaturalLanguage

enum RecipeRequestLanguage {
    private static let minimumLanguageConfidence = 0.8

    static func name(for text: String, locale: Locale) -> String {
        let identifier = identifier(for: text, locale: locale)
        return Locale(identifier: "en").localizedString(forIdentifier: identifier) ?? identifier
    }

    static func identifier(for text: String, locale: Locale) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        let hypothesis = recognizer.languageHypotheses(withMaximum: 1).first
        // Shared ingredient names are often ambiguous across languages.
        if let hypothesis, hypothesis.key != .undetermined, hypothesis.value >= minimumLanguageConfidence {
            return hypothesis.key.rawValue
        }
        return locale.identifier
    }
}
