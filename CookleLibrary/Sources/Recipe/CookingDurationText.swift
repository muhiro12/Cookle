import Foundation

enum CookingDurationText {
    private static let minuteUnit = #"(?:minutes?\b|minutos?\b|mins?\b\.?|分(?:鐘|钟)?)"#
    private static let otherUnit = #"""
        (?:(?: hours? | heures? | horas? | seconds? | secondes? | segundos? ) (?![a-z])
        | (?: hrs? | h | secs? | s ) (?![a-z]) \.?
        | 時間 | 小时 | 小時 | 秒 )
        """#
    private static let durationSeparator = #"(?:[-–—~〜～/⁄,、]|to|or|a|à|o|ou|and|et|y|から|至|到|と|和)"#
    private static let ambiguousPattern = #"""
        (?ix)
        \d+ \s* (?: \#(minuteUnit) \s* )? \#(durationSeparator) \s* \d+ \s* \#(minuteUnit)
        | \d+ \s* \. \s* \d+ \s* \#(minuteUnit)
        | \d+ \s* \#(otherUnit) \s* \#(durationSeparator)? \s* \d+ \s* \#(minuteUnit)
        | \d+ \s* \#(minuteUnit) \s* \#(durationSeparator)? \s* \d+ \s* \#(otherUnit)
        | \d+ \s* \#(minuteUnit) \s+ (?: and \s+ a \s+ half | et \s+ demie? | y \s+ medi[oa] ) \b
        | \d+ \s* 分 \s* (?: の \s* \d+ | 半 )
        """#

    static func containsAmbiguousMinutes(in text: String) -> Bool {
        text.range(of: ambiguousPattern, options: .regularExpression) != nil
    }

    /// Reads the first explicit whole-minute duration from normalized text.
    static func wholeMinutes(in text: String) -> Int? {
        let pattern = #"(?i)(?<![\d.,/⁄])[0-9]+\s*\#(minuteUnit)"#
        guard !containsAmbiguousMinutes(in: text),
              let range = text.range(of: pattern, options: .regularExpression) else {
            return nil
        }
        return Int(text[range].prefix(while: \.isNumber))
    }
}
