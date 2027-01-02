//
//  RecipeNavigationView.swift
//  Cookle Playgrounds
//
//  Created by Hiromu Nakano on 9/13/24.
//

import SwiftUI

struct RecipeNavigationView: View {
    @Environment(\.cookleHorizontalSizeClass)
    private var horizontalSizeClass

    @Binding private var recipe: Recipe?
    @State private var columnVisibility = NavigationSplitViewVisibility.all
    @State private var preferredCompactColumn = NavigationSplitViewColumn.sidebar
    @State private var hasAppliedInitialCompactColumn = false

    var body: some View {
        NavigationSplitView(
            columnVisibility: $columnVisibility,
            preferredCompactColumn: $preferredCompactColumn
        ) {
            RecipeListView(selection: $recipe)
                .cookleSplitSidebar(isExpanded: horizontalSizeClass == .regular)
        } detail: {
            if let recipe {
                RecipeView()
                    .environment(recipe)
            } else {
                SplitContentPlaceholder(
                    "No Recipe Selected",
                    revealList: horizontalSizeClass == .regular && columnVisibility == .detailOnly
                        ? { columnVisibility = .all }
                        : nil
                )
            }
        }
        .task {
            applyInitialCompactColumnIfNeeded()
        }
        .onChange(of: recipe?.persistentModelID) {
            if recipe == nil {
                columnVisibility = SplitColumnVisibilityPolicy.revealSidebar(
                    from: columnVisibility,
                    isThreeColumn: false
                )
            }
            syncPreferredCompactColumn()
        }
    }

    init(selection: Binding<Recipe?> = .constant(nil)) {
        _recipe = selection
    }
}

private extension RecipeNavigationView {
    func applyInitialCompactColumnIfNeeded() {
        guard !hasAppliedInitialCompactColumn else {
            return
        }

        hasAppliedInitialCompactColumn = true
        syncPreferredCompactColumn()
    }

    func syncPreferredCompactColumn() {
        preferredCompactColumn = CompactSplitColumnPolicy.twoColumn(
            hasDetailSelection: recipe != nil
        )
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    RecipeNavigationView()
}
