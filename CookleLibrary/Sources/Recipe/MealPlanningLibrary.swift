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
    private var localRecipes = [String: [Reference]]()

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
        // Exact dish-name lookups stay local, including recipes outside this request's context.
        let catalog = recipes.map { recipe in
            Reference(id: recipe.id, name: recipe.name.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        localRecipes = Dictionary(grouping: Set(catalog + references)) { $0.name.lowercased() }
    }

    private static func mentionedNames(in prose: String, names: Set<String>) -> Set<String> {
        // Count a Japanese particle as a boundary only when it is an entire word.
        let particles: Set<String> = ["は", "が", "を", "に", "と", "で", "も", "の", "か", "かな"]
        var afterParticle = Set<String.Index>()
        var beforeParticle = Set<String.Index>()
        prose.enumerateSubstrings(in: prose.startIndex..., options: .byWords) { word, range, _, _ in
            if let word, particles.contains(word) {
                afterParticle.insert(range.upperBound)
                beforeParticle.insert(range.lowerBound)
            }
        }
        var mentioned = Set<String>()
        var occupied = [Range<String.Index>]()
        // Reserve longer mentions first so a saved name inside another dish does not also link.
        for name in names.sorted(by: { $0.count > $1.count }) {
            for match in prose.matches(of: Regex<Substring>(verbatim: name).ignoresCase()) {
                let range = match.range
                let preceding = prose[..<range.lowerBound].last
                let following = prose[range.upperBound...].first
                let hasPrefix = preceding?.isLetter == true || preceding?.isNumber == true
                let hasSuffix = following?.isLetter == true || following?.isNumber == true
                guard !hasPrefix || afterParticle.contains(range.lowerBound),
                      !hasSuffix || beforeParticle.contains(range.upperBound),
                      !occupied.contains(where: { $0.overlaps(range) }) else {
                    continue
                }
                mentioned.insert(name)
                occupied.append(range)
            }
        }
        return mentioned
    }

    /// Model input contains only the selected recipe summaries and meal groupings.
    public func promptContext() throws -> String? {
        guard !references.isEmpty else {
            return nil
        }
        return try String(bytes: JSONEncoder().encode(facts), encoding: .utf8)
    }

    /// Resolve names from the provided context and exact dish suggestions against the local catalog.
    public func mentionedRecipes(in reply: String) -> [Reference] {
        let parsed = MealPlanningConversation.Turn.parse(reply)
        return mentionedRecipes(dishes: parsed.dishes, prose: parsed.prose)
    }

    func mentionedRecipes(dishes: [String], prose: String) -> [Reference] {
        let mentioned = Self.mentionedNames(in: prose, names: Set(references.map { $0.name.lowercased() }))
        var matches = references.filter { reference in
            let name = reference.name.lowercased()
            return mentioned.contains(name) && localRecipes[name]?.count == 1
        }
        for dish in dishes {
            if let candidates = localRecipes[dish.lowercased()], candidates.count == 1,
               let recipe = candidates.first, !matches.contains(recipe) {
                matches.append(recipe)
            }
        }
        return matches
    }

    func containsRecipe(named dish: String) -> Bool {
        localRecipes[dish.lowercased()] != nil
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
