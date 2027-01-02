import SwiftData
import SwiftUI

struct DiaryNavigationView: View {
    @Environment(\.cookleHorizontalSizeClass)
    private var horizontalSizeClass
    @Environment(\.modelContext)
    private var context
    @Binding private var diary: Diary?
    @Binding private var recipe: Recipe?
    @State private var columnVisibility = NavigationSplitViewVisibility.all
    @State private var preferredCompactColumn = NavigationSplitViewColumn.sidebar
    @State private var hasAppliedInitialCompactColumn = false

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
        } content: {
            if let diary {
                DiaryView(selection: $recipe)
                    .environment(diary)
            } else if fallbackSourceColumn == .content {
                DiaryListView(selection: $diary)
            } else {
                SplitContentPlaceholder("No Diary Selected")
            }
        } detail: {
            if fallbackSourceColumn == .detail {
                DiaryListView(selection: $diary)
            } else if diary != nil, let recipe {
                RecipeView()
                    .environment(recipe)
            } else {
                SplitContentPlaceholder(
                    "No Recipe Selected",
                    revealList: diary != nil && horizontalSizeClass == .regular && columnVisibility == .detailOnly
                        ? { columnVisibility = .doubleColumn }
                        : nil
                )
            }
        }
        .task {
            applyInitialCompactColumnIfNeeded()
        }
        .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave, object: context)) { notification in
            let key = ModelContext.NotificationKey.deletedIdentifiers.rawValue
            if let selectedID = diary?.persistentModelID,
               let deletedIDs = notification.userInfo?[key] as? [PersistentIdentifier],
               deletedIDs.contains(selectedID) {
                diary = nil
            }
        }
        .onChange(of: diary?.persistentModelID) {
            recipe = nil
            if diary == nil {
                columnVisibility = SplitColumnVisibilityPolicy.revealSidebar(
                    from: columnVisibility,
                    isThreeColumn: true
                )
            } else if horizontalSizeClass == .regular {
                columnVisibility = SplitColumnVisibilityPolicy.revealContent(
                    from: columnVisibility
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
    var fallbackSourceColumn: NavigationSplitViewColumn? {
        SplitColumnVisibilityPolicy.fallbackSourceColumn(
            from: columnVisibility,
            hasContentSelection: diary != nil,
            isExpanded: horizontalSizeClass == .regular
        )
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
            hasContentSelection: diary != nil,
            hasDetailSelection: recipe != nil
        )
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    DiaryNavigationView()
}
