//
//  InferredRecipe.swift
//  Cookle
//
//  Created by Hiromu Nakano on 2025/06/17.
//

import CookleLibrary
import FoundationModels

/// Best-effort recipe structure inferred from free-form text.
@available(iOS 26.0, macOS 26.0, *)
@Generable(
    description: "Structured recipe form fields extracted conservatively from recipe-like text."
)
public struct InferredRecipe {
    /// Recipe name.
    @Guide(
        description: "Recipe or dish name stated in the input. Leave empty if unknown."
    )
    public var name: String
    /// Number of servings.
    @Guide(
        description: "Explicit single serving count. Use 0 for unknown counts, ranges, or yield in items."
    )
    public var servingSize: Int
    /// Cooking time in minutes.
    @Guide(
        description: "Cooking time in minutes only when explicitly stated. Use 0 if unknown."
    )
    public var cookingTime: Int
    /// Ingredient/amount pairs.
    @Guide(
        description: "Ingredient entries explicitly listed in the input. Omit entries that are not stated."
    )
    public var ingredients: [InferredRecipeIngredient]
    /// Cooking steps.
    @Guide(
        description: "Source steps in order, retaining warnings, equipment settings, and durations."
    )
    public var steps: [String]
    /// Category labels.
    @Guide(
        description: """
        Short recipe categories only when clearly provided in the input. Ingredient group markers such as A or B \
        are not categories. Otherwise return an empty array.
        """
    )
    public var categories: [String]
    /// Free-form note.
    @Guide(
        description: "Extra recipe note text that is explicit in the input and does not belong in ingredients or steps."
    )
    public var note: String

    var recipeInferenceResult: RecipeInferenceResult {
        .init(
            name: name,
            servingSize: servingSize,
            cookingTime: cookingTime,
            ingredients: ingredients.map(\.recipeInferenceIngredient),
            steps: steps,
            categories: categories,
            note: note
        )
    }

    /// Creates an inferred recipe value.
    public init(
        name: String,
        servingSize: Int,
        cookingTime: Int,
        ingredients: [InferredRecipeIngredient],
        steps: [String],
        categories: [String],
        note: String
    ) {
        self.name = name
        self.servingSize = servingSize
        self.cookingTime = cookingTime
        self.ingredients = ingredients
        self.steps = steps
        self.categories = categories
        self.note = note
    }
}
