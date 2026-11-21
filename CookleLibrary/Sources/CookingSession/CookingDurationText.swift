import Foundation

enum CookingDurationText {
    private static let minuteUnit = #"(?:minutes?\b|minutos?\b|mins?\b|分(?:钟)?)"#
    private static let ambiguousPattern = #"""
        (?ix)
        \d+ \s* (?: \#(minuteUnit) \s* )?
        (?: [-–—~〜～] | to | or | a | à | o | ou | / | [.,]
        | (?: hours? | hrs? | heures? | horas? | h | 時間 | 小时 | 小時 )
        \s* (?: and | et | y | と | 和 | [,、] )? ) \s*
        \d+ \s* \#(minuteUnit)
        | \d+ \s* \#(minuteUnit) \s* (?: and | et | y | と | 和 | [,、] )? \s*
        \d+ \s* (?: seconds? | secs? | secondes? | segundos? | 秒 )
        | \d+ \s* 分 \s* (?: の \s* \d+ | 半 )
        """#

    static func containsAmbiguousMinutes(in text: String) -> Bool {
        text.range(of: ambiguousPattern, options: .regularExpression) != nil
    }

    /// Reads the first explicit whole-minute duration from normalized text.
    static func wholeMinutes(in text: String) -> Int? {
        let pattern = #"(?i)(?<![\d.,/])[0-9]+\s*\#(minuteUnit)"#
        guard !containsAmbiguousMinutes(in: text),
              let range = text.range(of: pattern, options: .regularExpression) else {
            return nil
        }
        return Int(text[range].prefix(while: \.isNumber))
    }
}
