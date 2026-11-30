import Foundation
import NaturalLanguage

enum RecipeRequestLanguage {
    private static let minimumLanguageConfidence = 0.8

    static func name(for text: String, locale: Locale) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        let hypothesis = recognizer.languageHypotheses(withMaximum: 1).first
        let languageIdentifier: String
        // Shared ingredient names are often ambiguous across languages.
        if let hypothesis, hypothesis.key != .undetermined, hypothesis.value >= minimumLanguageConfidence {
            languageIdentifier = hypothesis.key.rawValue
        } else {
            languageIdentifier = locale.identifier
        }
        return Locale(identifier: "en").localizedString(forIdentifier: languageIdentifier) ?? languageIdentifier
    }
}
