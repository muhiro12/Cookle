import SwiftUI

struct WatchRecipeView: View {
    private enum Page {
        case ingredients
        case steps
        case note
    }

    @State private var selectedPage: Page
    @FocusState private var focusedPage: Page?

    let recipe: RecentRecipe

    var body: some View {
        TabView(selection: $selectedPage) {
            if !recipe.ingredients.isEmpty {
                page(.ingredients, title: "Ingredients") {
                    ForEach(recipe.ingredients.indices, id: \.self) { index in
                        Text(verbatim: recipe.ingredients[index])
                    }
                }
            }
            if !recipe.steps.isEmpty {
                page(.steps, title: "Steps") {
                    ForEach(recipe.steps.indices, id: \.self) { index in
                        VStack(alignment: .leading) {
                            Text("Step \(index + 1)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(verbatim: recipe.steps[index])
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            if !recipe.note.isEmpty {
                page(.note, title: "Note") {
                    Text(verbatim: recipe.note)
                }
            }
        }
        .tabViewStyle(.page)
        .onChange(of: selectedPage, initial: true) {
            focusedPage = selectedPage
        }
        .navigationTitle(Text(verbatim: recipe.title))
    }

    init(recipe: RecentRecipe) {
        self.recipe = recipe
        if !recipe.ingredients.isEmpty {
            _selectedPage = .init(initialValue: .ingredients)
        } else if !recipe.steps.isEmpty {
            _selectedPage = .init(initialValue: .steps)
        } else {
            _selectedPage = .init(initialValue: .note)
        }
    }

    private func page(
        _ page: Page,
        title: LocalizedStringKey,
        @ViewBuilder content: () -> some View
    ) -> some View {
        List {
            Section {
                content()
            } header: {
                Text(title)
            }
        }
        .listStyle(.plain)
        .focused($focusedPage, equals: page)
        .tag(page)
    }
}

#Preview {
    NavigationStack {
        if let recipe = CookleSampleProfile.longText.watchRecipe() {
            WatchRecipeView(recipe: recipe)
        }
    }
}
