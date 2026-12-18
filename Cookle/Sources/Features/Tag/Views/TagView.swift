//
//  TagView.swift
//  Cookle
//
//  Created by Hiromu Nakano on 2024/04/15.
//

import MHUI
import SwiftData
import SwiftUI

struct TagView<T: Tag>: View {
    @Environment(T.self)
    private var tag

    @Binding private var tagSelection: T?
    @Binding private var recipe: Recipe?

    @State private var editingTag: T?

    var body: some View {
        List(selection: $recipe) {
            CookleSelectionRows {
                recipeSection
                datesSection
                actionSection
            }
        }
        .mhListChrome(.content)
        .sheet(item: $editingTag) { tag in
            TagFormNavigationView<T>()
                .environment(tag)
        }
        .navigationTitle(tag.value)
        .toolbar {
            ToolbarItem {
                editButton
            }
        }
    }

    init(
        tagSelection: Binding<T?> = .constant(nil),
        recipeSelection: Binding<Recipe?> = .constant(nil)
    ) {
        _tagSelection = tagSelection
        _recipe = recipeSelection
    }
}

private extension TagView {
    var recipeSection: some View {
        Section {
            if (tag.recipes ?? []).isEmpty {
                Text("Not used in any recipe.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach((tag.recipes ?? [])) { rowRecipe in
                    NavigationLink(value: rowRecipe) {
                        RecipeLabel()
                            .labelStyle(.titleAndLargeIcon)
                            .environment(rowRecipe)
                    }
                }
            }
        } header: {
            MHSectionHeader("Recipes")
        }
    }

    var datesSection: some View {
        Section {
            LabeledContent("Created At") {
                Text(tag.createdTimestamp, format: .dateTime.year().month().day())
            }
            .mhKeyValueLayout(.vertical)
            LabeledContent("Updated At") {
                Text(tag.modifiedTimestamp, format: .dateTime.year().month().day())
            }
            .mhKeyValueLayout(.vertical)
        }
    }

    var editButton: some View {
        EditTagButton<T> {
            editingTag = tag
        }
    }

    var actionSection: some View {
        Section {
            MergeDuplicateTagButton<T>()
            editButton
            deleteSectionButton
        }
    }

    @ViewBuilder var deleteSectionButton: some View {
        if let category = tag as? Category {
            DeleteCategoryButton {
                tagSelection = nil
            }
            .environment(category)
        } else if let ingredient = tag as? Ingredient {
            DeleteIngredientButton {
                tagSelection = nil
            }
            .environment(ingredient)
            if !(ingredient.recipes ?? []).isEmpty {
                Text(
                    IngredientDeleteCopy.inUseMessage(
                        value: ingredient.value,
                        recipeCount: (ingredient.recipes ?? []).count
                    )
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var ingredients: [Ingredient]
    NavigationStack {
        TagView<Ingredient>()
            .environment(ingredients[0])
    }
}
