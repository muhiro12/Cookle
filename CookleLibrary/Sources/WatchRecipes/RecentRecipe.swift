import Foundation

/// A recently opened recipe prepared for reading on a paired Watch.
///
/// This is regenerable cached content, not a live mirror of the recipe.
public struct RecentRecipe: Codable, Hashable, Identifiable, Sendable {
    /// The stable identifier of the source recipe.
    public let recipeID: String
    public let title: String
    public let ingredients: [String]
    public let note: String
    public let steps: [String]
    /// The recipe's modification date when this entry was prepared.
    public let updatedAt: Date

    public var hasReadableContent: Bool {
        !ingredients.isEmpty || !steps.isEmpty || !note.isEmpty
    }

    public var id: String {
        recipeID
    }

    public init(
        recipeID: String,
        title: String,
        steps: [String],
        updatedAt: Date,
        ingredients: [String] = [],
        note: String = ""
    ) {
        self.recipeID = recipeID
        self.title = title
        self.ingredients = ingredients.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        self.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        self.steps = steps.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        self.updatedAt = updatedAt
    }

    /// Version one caches carry the title and steps only.
    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            recipeID: values.decode(String.self, forKey: .recipeID),
            title: values.decode(String.self, forKey: .title),
            steps: values.decode([String].self, forKey: .steps),
            updatedAt: values.decode(Date.self, forKey: .updatedAt),
            ingredients: values.decodeIfPresent([String].self, forKey: .ingredients) ?? [],
            note: values.decodeIfPresent(String.self, forKey: .note) ?? ""
        )
    }
}
