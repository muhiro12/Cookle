/// Validated form data used for recipe create and update flows.
public struct RecipeFormDraft: Sendable {
    public var name: String
    /// Explicitly assigning photos sets the replacement for an update.
    public var photos: [PhotoData] {
        get {
            photoEdit.photos
        }
        set {
            photoEdit = .replace(newValue)
        }
    }

    // A missing photo edit preserves the target relations on update.
    var photoEdit: RecipePhotoEdit
    public var servingSize: Int
    public var cookingTime: Int
    public var ingredients: [RecipeFormIngredientInput]
    public var steps: [String]
    public var categories: [String]
    public var note: String

    public init(
        name: String,
        photos: [PhotoData],
        servingSize: Int,
        cookingTime: Int,
        ingredients: [RecipeFormIngredientInput],
        steps: [String],
        categories: [String],
        note: String
    ) {
        self.name = name
        self.photoEdit = .replace(photos)
        self.servingSize = servingSize
        self.cookingTime = cookingTime
        self.ingredients = ingredients
        self.steps = steps
        self.categories = categories
        self.note = note
    }
}
