struct SampleRecipeDefinition {
    var name: String
    var photoAssets: [SamplePhotoAsset]
    var servingSize: Int
    var cookingTime: Int
    var ingredients: [RecipeFormIngredientInput]
    var steps: [String]
    var categories: [String]
    var note: String
}
