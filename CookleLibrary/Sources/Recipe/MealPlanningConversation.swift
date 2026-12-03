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
        public let dishes: [String]

        /// Suggested dishes that can be drafted without duplicating a known saved recipe.
        public let draftSuggestions: [String]

        /// Present model prose as plain text without activating generated links.
        public var displayReply: String {
            Self.removingEmphasis(from: reply).replacing(/\[\[([^\[\]\r\n]+)\]\]/) { match in
                String(match.1)
            }
        }

        init(
            question: String,
            reply: String,
            savedRecipes: [MealPlanningLibrary.Reference],
            library: MealPlanningLibrary?
        ) {
            self.question = question
            self.reply = reply
            let parsed = Self.parse(reply)
            dishes = parsed.dishes
            self.savedRecipes = library?.mentionedRecipes(dishes: dishes, prose: parsed.prose) ?? savedRecipes
            draftSuggestions = dishes.filter { dish in
                if let library {
                    return !library.containsRecipe(named: dish)
                }
                return !savedRecipes.contains { $0.name.caseInsensitiveCompare(dish) == .orderedSame }
            }
        }

        static func parse(_ reply: String) -> (dishes: [String], prose: String) {
            let marker = /\[\[([^\[\]\r\n]+)\]\]|【([^【】\r\n]+)】(?=は(?:どう|いかが))/
            var names = [String]()
            var prose = [String]()
            for line in removingEmphasis(from: reply).split(whereSeparator: \.isNewline) {
                let marked = line.matches(of: marker)
                if !marked.isEmpty {
                    names += marked.compactMap { match in
                        (match.1 ?? match.2)?.trimmingCharacters(in: .whitespaces)
                    }
                    prose.append(String(line.replacing(marker, with: " ")))
                } else if let name = labeledDish(in: line) {
                    names.append(name)
                } else {
                    prose.append(String(line))
                }
            }
            var seen = Set<String>()
            let choices = names.filter { name in
                !name.isEmpty && name != "料理名" && name.lowercased() != "dish name" && seen.insert(name).inserted
            }
            return (choices, prose.joined(separator: "\n"))
        }

        private static func labeledDish(in line: Substring) -> String? {
            let plain = line.trimmingCharacters(in: .whitespaces)
            if let labeled = plain.wholeMatch(of: /(?:主菜|副菜)\s*[:：]\s*([^。！？!?：:「」*【】\[\]]+)/) {
                return String(labeled.1)
            }
            if let quoted = plain.wholeMatch(of: /(?:主菜|副菜)は「([^「」]+)」です。?/) {
                return String(quoted.1)
            }
            return nil
        }

        private static func removingEmphasis(from reply: String) -> String {
            reply.replacing(/\*\*([^*\r\n]+)\*\*/) { match in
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

    public mutating func append(
        question: String,
        reply: String,
        savedRecipes: [MealPlanningLibrary.Reference] = []
    ) {
        turns.append(.init(question: question, reply: reply, savedRecipes: savedRecipes, library: nil))
    }

    /// Resolve the suggested dishes locally after a successful reply.
    public mutating func append(question: String, reply: String, library: MealPlanningLibrary?) {
        turns.append(.init(question: question, reply: reply, savedRecipes: [], library: library))
    }
}
