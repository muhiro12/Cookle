import Foundation
import MHUI
import SwiftData
import SwiftUI
import TipKit

struct RecipeListView: View {
    private enum LegacyStorage {
        static let isRecipeBrowseSortAscendingKey = "C2hL9rTa"
    }

    @Environment(\.isPresented)
    private var isPresented
    @Environment(\.modelContext)
    private var context
    @Query(.recipes(.all))
    private var allRecipes: [Recipe]

    @Binding private var recipe: Recipe?

    @AppStorage(
        \.recipeBrowseSortSelection,
        default: RecipeBrowseSortSelection.recentlyViewedDescending.rawValue
    )
    private var recipeBrowseSortSelectionRawValue

    private let addRecipeTip = AddRecipeTip()

    var body: some View {
        contentView()
            .cookleTopLevelNavigationChrome("Recipes")
            .toolbar {
                if !allRecipes.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        sortMenu
                    }
                    ToolbarItem(placement: .primaryAction) {
                        AddRecipeButton()
                    }
                }
                if isPresented {
                    ToolbarItem(placement: .cancellationAction) {
                        CloseButton()
                    }
                }
            }
            .task {
                migrateLegacyRecipeBrowseSortSelectionIfNeeded()
            }
    }

    init(selection: Binding<Recipe?> = .constant(nil)) {
        _recipe = selection
    }
}

private extension RecipeListView {
    var recipeListView: some View {
        List(selection: $recipe) {
            CookleSelectionRows {
                if let lastOpenedRecipe = try? RecipeOperations.lastOpenedRecipe(context: context) {
                    Section {
                        RecipeTopReturnButton(
                            recipeName: lastOpenedRecipe.name
                        ) {
                            if let currentRecipe = try? RecipeOperations.lastOpenedRecipe(context: context) {
                                $recipe.cookleSelectForNavigation(currentRecipe)
                            }
                        }
                    }
                }

                Section {
                    ForEach(sortedRecipes) { recipe in
                        recipeRow(for: recipe)
                    }
                }
            }
        }
        .mhListChrome(.content, background: .native)
    }

    var emptyStateView: some View {
        ContentUnavailableView {
            Label("No Recipes Yet", systemImage: "document")
        } description: {
            Text("Add a recipe to start building your collection.")
        } actions: {
            AddRecipeButton()
                .cooklePopoverTip(
                    addRecipeTip,
                    arrowEdge: .top
                )
        }
        .cookleEmptyState()
    }

    var sortedRecipes: [Recipe] {
        RecipeOperations.browse(
            allRecipes,
            sortMode: recipeBrowseSortSelection.sortMode,
            isAscending: recipeBrowseSortSelection.isAscending
        )
    }

    var recipeBrowseSortSelection: RecipeBrowseSortSelection {
        if let selection = RecipeBrowseSortSelection(
            rawValue: recipeBrowseSortSelectionRawValue
        ) {
            return selection
        }
        if let legacySortMode = RecipeBrowseSortMode(
            rawValue: recipeBrowseSortSelectionRawValue
        ) {
            return .init(
                sortMode: legacySortMode,
                isAscending: legacyIsRecipeBrowseSortAscending
            )
        }
        return .recentlyViewedDescending
    }

    var recipeBrowseSortModeBinding: Binding<RecipeBrowseSortMode> {
        .init {
            recipeBrowseSortSelection.sortMode
        } set: { sortMode in
            recipeBrowseSortSelectionRawValue = RecipeBrowseSortSelection(
                sortMode: sortMode,
                isAscending: recipeBrowseSortSelection.isAscending
            )
            .rawValue
        }
    }

    var recipeBrowseSortAscendingBinding: Binding<Bool> {
        .init {
            recipeBrowseSortSelection.isAscending
        } set: { isAscending in
            recipeBrowseSortSelectionRawValue = RecipeBrowseSortSelection(
                sortMode: recipeBrowseSortSelection.sortMode,
                isAscending: isAscending
            )
            .rawValue
        }
    }

    var legacyIsRecipeBrowseSortAscending: Bool {
        let defaults = CooklePreferences.standardUserDefaults
        guard defaults.object(
            forKey: LegacyStorage.isRecipeBrowseSortAscendingKey
        ) != nil else {
            return true
        }
        return defaults.bool(
            forKey: LegacyStorage.isRecipeBrowseSortAscendingKey
        )
    }

    var sortMenu: some View {
        Menu {
            Picker("Sort", selection: recipeBrowseSortModeBinding) {
                ForEach(RecipeBrowseSortMode.allCases) { sortMode in
                    Text(sortMode.title)
                        .tag(sortMode)
                }
            }
            .pickerStyle(.inline)

            Toggle("Ascending", isOn: recipeBrowseSortAscendingBinding)
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down")
        }
        .menuOrder(.fixed)
    }

    @ViewBuilder
    func contentView() -> some View {
        if !allRecipes.isEmpty {
            recipeListView
        } else {
            emptyStateView
        }
    }

    func recipeRow(for rowRecipe: Recipe) -> some View {
        NavigationLink(value: rowRecipe) {
            RecipeLabel()
                .labelStyle(.titleAndLargeIcon)
                .environment(rowRecipe)
        }
    }

    func migrateLegacyRecipeBrowseSortSelectionIfNeeded() {
        guard RecipeBrowseSortSelection(
            rawValue: recipeBrowseSortSelectionRawValue
        ) == nil else {
            return
        }
        guard let legacySortMode = RecipeBrowseSortMode(
            rawValue: recipeBrowseSortSelectionRawValue
        ) else {
            return
        }

        recipeBrowseSortSelectionRawValue = RecipeBrowseSortSelection(
            sortMode: legacySortMode,
            isAscending: legacyIsRecipeBrowseSortAscending
        )
        .rawValue
        CooklePreferences.standardUserDefaults.removeObject(
            forKey: LegacyStorage.isRecipeBrowseSortAscendingKey
        )
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    NavigationStack {
        RecipeListView()
    }
}
