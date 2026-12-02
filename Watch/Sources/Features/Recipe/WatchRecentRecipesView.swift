import SwiftUI

struct WatchRecentRecipesView: View {
    @EnvironmentObject private var store: WatchRecipeStore

    var body: some View {
        Group {
            if let recipes = store.catalog?.recipes, !recipes.isEmpty {
                List(recipes) { recipe in
                    NavigationLink(value: recipe) {
                        Text(verbatim: recipe.title)
                    }
                }
            } else {
                ContentUnavailableView {
                    Label("Recent Recipes", systemImage: "book")
                } description: {
                    Text("Recipes you open on iPhone appear here.")
                }
            }
        }
        .navigationTitle("Recent Recipes")
        .navigationDestination(for: RecentRecipe.self) { recipe in
            WatchRecipeView(recipe: recipe)
        }
    }
}
