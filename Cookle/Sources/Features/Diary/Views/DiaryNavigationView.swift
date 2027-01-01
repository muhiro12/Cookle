import SwiftData
import SwiftUI

struct DiaryNavigationView: View {
    @Environment(\.horizontalSizeClass)
    private var horizontalSizeClass
    @Binding private var diary: Diary?
    @Binding private var recipe: Recipe?
    @State private var columnVisibility = NavigationSplitViewVisibility.all
    @State private var preferredCompactColumn = NavigationSplitViewColumn.sidebar
    @State private var hasAppliedInitialCompactColumn = false
    @State private var hasCompletedInitialSidebarPresentation = false

    var body: some View {
        let usesSidebarToolbar = horizontalSizeClass == .regular

        NavigationSplitView(
            columnVisibility: $columnVisibility,
            preferredCompactColumn: $preferredCompactColumn
        ) {
            DiaryListView(
                selection: $diary,
                usesSidebarToolbar: usesSidebarToolbar
            )
            .cookleSplitSidebar(isExpanded: horizontalSizeClass == .regular)
            .cookleObserveInitialSidebarPresentation(
                columnVisibility: $columnVisibility,
                hasCompletedInitialPresentation: $hasCompletedInitialSidebarPresentation
            )
        } content: {
            if let diary {
                DiaryView(selection: $recipe)
                    .environment(diary)
            } else {
                SplitContentPlaceholder("No Diary Selected")
            }
        } detail: {
            if diary != nil, let recipe {
                RecipeView()
                    .environment(recipe)
            } else {
                SplitContentPlaceholder("No Recipe Selected")
            }
        }
        .cookleRecoverInitialSidebar(
            columnVisibility: $columnVisibility,
            hasContentSelection: diary != nil,
            hasCompletedInitialPresentation: $hasCompletedInitialSidebarPresentation
        )
        .task {
            applyInitialCompactColumnIfNeeded()
        }
        .onChange(of: diary?.persistentModelID) {
            recipe = nil
            if diary == nil {
                columnVisibility = SplitColumnVisibilityPolicy.revealSidebar(
                    from: columnVisibility,
                    isThreeColumn: true
                )
            }
            syncPreferredCompactColumn()
        }
        .onChange(of: recipe?.persistentModelID) {
            if recipe == nil, diary != nil {
                columnVisibility = SplitColumnVisibilityPolicy.revealContent(
                    from: columnVisibility
                )
            }
            syncPreferredCompactColumn()
        }
    }

    init(
        selection: Binding<Diary?> = .constant(nil),
        recipeSelection: Binding<Recipe?> = .constant(nil)
    ) {
        _diary = selection
        _recipe = recipeSelection
    }
}

private extension DiaryNavigationView {
    func applyInitialCompactColumnIfNeeded() {
        guard !hasAppliedInitialCompactColumn else {
            return
        }

        hasAppliedInitialCompactColumn = true
        syncPreferredCompactColumn()
    }

    func syncPreferredCompactColumn() {
        preferredCompactColumn = CompactSplitColumnPolicy.threeColumn(
            hasContentSelection: diary != nil,
            hasDetailSelection: recipe != nil
        )
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    DiaryNavigationView()
}
