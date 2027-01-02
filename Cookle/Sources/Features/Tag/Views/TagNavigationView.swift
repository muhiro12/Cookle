import SwiftData
import SwiftUI

struct TagNavigationView<T: Tag & Identifiable>: View {
    @Environment(\.cookleHorizontalSizeClass)
    private var horizontalSizeClass

    @Binding private var tag: T?
    @Binding private var recipe: Recipe?
    @State private var columnVisibility = NavigationSplitViewVisibility.all
    @State private var preferredCompactColumn = NavigationSplitViewColumn.sidebar
    @State private var hasAppliedInitialCompactColumn = false

    var body: some View {
        NavigationSplitView(
            columnVisibility: $columnVisibility,
            preferredCompactColumn: $preferredCompactColumn
        ) {
            TagListView<T>(selection: $tag)
                .cookleSplitSidebar(isExpanded: horizontalSizeClass == .regular)
        } content: {
            if let tag {
                TagView<T>(
                    tagSelection: $tag,
                    recipeSelection: $recipe
                )
                .environment(tag)
            } else {
                SplitContentPlaceholder(
                    "Nothing Selected",
                    revealList: fallbackSourceColumn == .content
                        ? { columnVisibility = .all }
                        : nil
                )
            }
        } detail: {
            if tag != nil, let recipe {
                RecipeView()
                    .environment(recipe)
            } else {
                SplitContentPlaceholder(
                    "No Recipe Selected",
                    revealList: revealDetailUpstream
                )
            }
        }
        .task {
            applyInitialCompactColumnIfNeeded()
        }
        .onChange(of: tag?.persistentModelID) {
            recipe = nil
            if tag == nil {
                columnVisibility = SplitColumnVisibilityPolicy.revealSidebar(
                    from: columnVisibility,
                    isThreeColumn: true
                )
            }
            syncPreferredCompactColumn()
        }
        .onChange(of: recipe?.persistentModelID) {
            if recipe == nil, tag != nil {
                columnVisibility = SplitColumnVisibilityPolicy.revealContent(
                    from: columnVisibility
                )
            }
            syncPreferredCompactColumn()
        }
        .recipeFormPresentationHost()
    }

    init(
        selection: Binding<T?> = .constant(nil),
        recipeSelection: Binding<Recipe?> = .constant(nil)
    ) {
        _tag = selection
        _recipe = recipeSelection
    }
}

private extension TagNavigationView {
    var fallbackSourceColumn: NavigationSplitViewColumn? {
        SplitColumnVisibilityPolicy.fallbackSourceColumn(
            from: columnVisibility,
            hasContentSelection: tag != nil,
            isExpanded: horizontalSizeClass == .regular
        )
    }

    var revealDetailUpstream: (() -> Void)? {
        guard horizontalSizeClass == .regular, columnVisibility == .detailOnly else {
            return nil
        }

        return {
            columnVisibility = tag == nil ? .all : .doubleColumn
        }
    }

    func applyInitialCompactColumnIfNeeded() {
        guard !hasAppliedInitialCompactColumn else {
            return
        }

        hasAppliedInitialCompactColumn = true
        syncPreferredCompactColumn()
    }

    func syncPreferredCompactColumn() {
        preferredCompactColumn = CompactSplitColumnPolicy.threeColumn(
            hasContentSelection: tag != nil,
            hasDetailSelection: recipe != nil
        )
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    TagNavigationView<Ingredient>()
}
