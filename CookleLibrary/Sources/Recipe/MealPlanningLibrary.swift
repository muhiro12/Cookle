import Foundation
import SwiftData

/// A per-request selection of recipe facts and meals. Store identifiers stay on this device.
public struct MealPlanningLibrary {
    public struct Reference: Identifiable, Hashable, Sendable {
        public let id: Recipe.ID
        public let name: String
    }

    private struct RecipeFacts: Encodable {
        let name: String
        let ingredients: [String]
        let servings: Int?
        let minutes: Int?
    }

    private struct Meal: Encodable {
        let daysAgo: Int
        let meal: String
        let dishes: [String]
    }

    private struct Facts: Encodable {
        var savedRecipes = [RecipeFacts]()
        var recentMeals = [Meal]()
    }

    private enum Limit {
        static let recipes = 5
        static let dates = 4
        static let meals = 6
        static let dishesPerMeal = 4
        static let ingredients = 8
        static let nameLength = 64
    }

    private var facts = Facts()
    private var references = [Reference]()

    /// Recipes are supplied in most-recently-edited order to break ties.
    @preconcurrency
    @MainActor
    public init(
        recipes: [Recipe],
        context: ModelContext,
        question: String,
        previousQuestions: String,
        now: Date = .now,
        calendar: Calendar = .current
    ) throws {
        let today = calendar.startOfDay(for: now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? now
        var descriptor = FetchDescriptor<Diary>(
            predicate: #Predicate { $0.date < tomorrow },
            sortBy: [.init(\.date, order: .reverse)]
        )
        descriptor.fetchLimit = Limit.dates
        for diary in try context.fetch(descriptor) {
            let day = calendar.startOfDay(for: diary.date)
            let daysAgo = calendar.dateComponents([.day], from: day, to: today).day ?? 0
            for type in DiaryObjectType.allCases.reversed() where facts.recentMeals.count < Limit.meals {
                let rows = (diary.objects ?? []).filter { $0.type == type }.sorted().compactMap(\.recipe)
                let dishes = rows.prefix(Limit.dishesPerMeal).compactMap { include($0) }
                if !dishes.isEmpty {
                    facts.recentMeals.append(.init(daysAgo: daysAgo, meal: type.id, dishes: dishes))
                }
            }
        }

        let diaryIDs = Set(references.map(\.id))
        let ranked = recipes
            .enumerated()
            .map { index, recipe in
                let terms = [recipe.name] + (recipe.ingredients ?? []).map(\.value)
                let score = terms.filter { !$0.isEmpty && question.localizedStandardContains($0) }.count
                let earlier = terms.filter { !$0.isEmpty && previousQuestions.localizedStandardContains($0) }.count
                return (recipe: recipe, rank: (score, earlier, diaryIDs.contains(recipe.id) ? 1 : 0, -index))
            }
            .sorted { $0.rank > $1.rank }
        for (recipe, _) in ranked.prefix(Limit.recipes) {
            guard let name = include(recipe) else {
                continue
            }
            let ingredients = (recipe.ingredients ?? []).prefix(Limit.ingredients).map { ingredient in
                String(ingredient.value.prefix(Limit.nameLength))
            }
            facts.savedRecipes.append(.init(
                name: name,
                ingredients: ingredients,
                servings: recipe.servingSize > 0 ? recipe.servingSize : nil,
                minutes: recipe.cookingTime > 0 ? recipe.cookingTime : nil
            ))
        }
    }

    /// Only the records represented in this bounded JSON can produce links for this reply.
    public func promptContext() throws -> String? {
        guard !references.isEmpty else {
            return nil
        }
        return try String(bytes: JSONEncoder().encode(facts), encoding: .utf8)
    }

    /// Resolve names in the reply only when the supplied records identify an unambiguous recipe.
    public func mentionedRecipes(in reply: String) -> [Reference] {
        var mentioned = Set(reply.matches(of: /\[\[([^\[\]\r\n]+)\]\]/).map { match in
            String(match.1).trimmingCharacters(in: .whitespaces).lowercased()
        })
        var prose = reply.replacing(/\[\[[^\[\]\r\n]+\]\]/, with: " ")
        let groups = Dictionary(grouping: references) { $0.name.lowercased() }
        // Match longer names first so a mention of curry udon does not also open curry.
        for name in groups.keys.sorted(by: { $0.count > $1.count }) {
            let escaped = NSRegularExpression.escapedPattern(for: name)
            let pattern = "(?<![a-z0-9])" + escaped + "(?![a-z0-9])"
            if prose.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil {
                mentioned.insert(name)
                prose = prose.replacingOccurrences(
                    of: pattern, with: " ", options: [.regularExpression, .caseInsensitive]
                )
            }
        }
        return references.filter { reference in
            let name = reference.name.lowercased()
            return mentioned.contains(name) && groups[name]?.count == 1
        }
    }

    private mutating func include(_ recipe: Recipe) -> String? {
        let name = recipe.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name.count <= Limit.nameLength else {
            return nil
        }
        if !references.contains(where: { $0.id == recipe.id }) {
            references.append(.init(id: recipe.id, name: name))
        }
        return name
    }
}
