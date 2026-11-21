import Foundation

/// Parses timer suggestions from recipe step text.
public enum CookingTimerSuggestionParser {
    /// Returns a timer suggestion when the step contains an explicit minute value.
    public static func suggestedTimer(
        for step: String
    ) -> CookingTimerSuggestion? {
        let normalizedStep = (step.applyingTransform(
            .fullwidthToHalfwidth,
            reverse: false
        ) ?? step).lowercased()
        guard let minutes = CookingDurationText.wholeMinutes(in: normalizedStep),
              minutes > .zero,
              CookingSessionTimerSnapshot.seconds(forMinutes: minutes) != nil else {
            return nil
        }

        return .init(
            minutes: minutes
        )
    }
}
