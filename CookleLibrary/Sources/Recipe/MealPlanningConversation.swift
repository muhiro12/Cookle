import Foundation

/// The completed exchanges available to both the planner and a reviewed recipe request.
public struct MealPlanningConversation: Sendable {
    /// A question and the model reply accepted for that question.
    public struct Turn: Identifiable, Sendable {
        public let id = UUID()
        public let question: String
        public let reply: String
        public let savedRecipes: [MealPlanningLibrary.Reference]

        /// Prefer marked names. Some Japanese replies instead put one dish on an explicitly labeled line.
        public var dishes: [String] {
            var seen = Set<String>()
            let lines = reply.split(whereSeparator: \.isNewline)
            return lines.flatMap(Self.dishNames).filter { name in
                !name.isEmpty && seen.insert(name).inserted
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

        private static func dishNames(in line: Substring) -> [String] {
            let marked = line.matches(of: /\[\[([^\[\]\r\n]+)\]\]/)
            if !marked.isEmpty {
                return marked.map { match in
                    match.1.trimmingCharacters(in: .whitespaces)
                }
            }
            let plain = line.trimmingCharacters(in: .whitespaces)
            if let labeled = plain.wholeMatch(of: /(?:主菜|副菜)\s*[:：]\s*([^。！？!?：:「」*【】\[\]]+)/) {
                return [String(labeled.1)]
            }
            if let quoted = plain.wholeMatch(of: /(?:主菜|副菜)は「([^「」]+)」です。?/) {
                return [String(quoted.1)]
            }
            return []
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

    public mutating func append(
        question: String,
        reply: String,
        savedRecipes: [MealPlanningLibrary.Reference] = []
    ) {
        turns.append(.init(question: question, reply: reply, savedRecipes: savedRecipes))
    }
}
