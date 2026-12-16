import SwiftUI

struct ShareRecipePreview: View {
    let draft: SharedRecipeDraft
    let source: String
    let edit: () -> Void

    var body: some View {
        Form {
            recipeSection
            ingredientsSection
            if !draft.steps.isEmpty {
                Section("Steps") {
                    ForEach(draft.steps) { row in
                        Text(verbatim: row.text)
                    }
                }
            }
            if !draft.categories.isEmpty {
                Section("Categories") {
                    ForEach(draft.categories) { row in
                        Text(verbatim: row.text)
                    }
                }
            }
            if !draft.note.isEmpty {
                Section("Note") {
                    Text(verbatim: draft.note)
                }
            }
            Section {
                DisclosureGroup("Source Recipe Text") {
                    Text(verbatim: source)
                        .textSelection(.enabled)
                }
            }
        }
    }

    private var recipeSection: some View {
        Section {
            if !draft.name.isEmpty {
                Text(verbatim: draft.name)
                    .font(.headline)
            }
            if let servings = Int(draft.servingSize), servings > .zero {
                Text("Servings: \(servings)")
            }
            if let minutes = Int(draft.cookingTime), minutes > .zero {
                LabeledContent("Cooking Time") {
                    Text("\(minutes) min")
                }
            }
            Button("Edit", action: edit)
                .accessibilityIdentifier("SharedRecipeEdit")
        }
    }

    @ViewBuilder private var ingredientsSection: some View {
        if !draft.ingredients.isEmpty {
            Section("Ingredients") {
                ForEach(draft.ingredients) { row in
                    LabeledContent {
                        Text(verbatim: row.amount)
                    } label: {
                        Text(verbatim: row.ingredient)
                    }
                }
            }
        }
    }
}
