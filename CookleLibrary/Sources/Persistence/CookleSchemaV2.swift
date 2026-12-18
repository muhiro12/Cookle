import SwiftData

/// Current recipe library schema, including reading history.
public enum CookleSchemaV2: VersionedSchema {
    private static let majorVersion = 2

    public static var models: [any PersistentModel.Type] {
        [
            Diary.self,
            DiaryObject.self,
            Photo.self,
            PhotoObject.self,
            Recipe.self,
            Category.self,
            Ingredient.self,
            IngredientObject.self
        ]
    }

    public static var versionIdentifier: Schema.Version {
        .init(majorVersion, 0, 0)
    }
}
