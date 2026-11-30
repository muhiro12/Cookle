import Foundation

/// The completed exchanges available to both the planner and a reviewed recipe request.
public struct MealPlanningConversation: Sendable {
    /// A question and the model reply accepted for that question.
    public struct Turn: Identifiable, Sendable {
        public let id = UUID()
        public let question: String
        public let reply: String

        /// The model marks suggested dish names with double brackets. Unmarked prose stays readable.
        public var dishes: [String] {
            var seen = Set<String>()
            return reply.matches(of: /\[\[([^\[\]\r\n]+)\]\]/).compactMap { match in
                let name = match.1.trimmingCharacters(in: .whitespaces)
                guard !name.isEmpty, seen.insert(name).inserted else {
                    return nil
                }
                return name
            }
        }

        /// Present model prose as plain text without activating generated links.
        public var displayReply: String {
            reply.replacing(/\[\[([^\[\]\r\n]+)\]\]/) { match in
                String(match.1)
            }
            .replacing(/\*\*([^*\r\n]+)\*\*/) { match in
                String(match.1)
            }
        }
    }

    public private(set) var turns: [Turn]

    public init() {
        turns = []
    }

    /// Keep questions and replies together so later references and corrections reach the draft editor.
    public func recipeContext(userLabel: String, assistantLabel: String) -> String {
        turns.flatMap { turn in
            ["\(userLabel): \(turn.question)", "\(assistantLabel): \(turn.displayReply)"]
        }
        .joined(separator: "\n\n")
    }

    public mutating func append(question: String, reply: String) {
        turns.append(.init(question: question, reply: reply))
    }
}
