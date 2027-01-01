import SwiftData
import SwiftUI

struct PhotoNavigationView: View {
    @Environment(\.horizontalSizeClass)
    private var horizontalSizeClass

    @Binding private var photo: Photo?
    @State private var recipe: Recipe?
    @State private var columnVisibility = NavigationSplitViewVisibility.all
    @State private var preferredCompactColumn = NavigationSplitViewColumn.sidebar
    @State private var hasAppliedInitialCompactColumn = false
    @State private var hasCompletedInitialSidebarPresentation = false

    var body: some View {
        NavigationSplitView(
            columnVisibility: $columnVisibility,
            preferredCompactColumn: $preferredCompactColumn
        ) {
            PhotoListView(selection: $photo)
                .cookleSplitSidebar(isExpanded: horizontalSizeClass == .regular)
                .cookleObserveInitialSidebarPresentation(
                    columnVisibility: $columnVisibility,
                    hasCompletedInitialPresentation: $hasCompletedInitialSidebarPresentation
                )
        } content: {
            if let photo {
                PhotoView(
                    photoSelection: $photo,
                    recipeSelection: $recipe
                )
                .environment(photo)
            } else {
                SplitContentPlaceholder("No Photo Selected")
            }
        } detail: {
            if photo != nil, let recipe {
                RecipeView()
                    .environment(recipe)
            } else {
                SplitContentPlaceholder("No Recipe Selected")
            }
        }
        .cookleRecoverInitialSidebar(
            columnVisibility: $columnVisibility,
            hasContentSelection: photo != nil,
            hasCompletedInitialPresentation: $hasCompletedInitialSidebarPresentation
        )
        .task {
            applyInitialCompactColumnIfNeeded()
        }
        .onChange(of: photo?.persistentModelID) {
            recipe = nil
            if photo == nil {
                columnVisibility = SplitColumnVisibilityPolicy.revealSidebar(
                    from: columnVisibility,
                    isThreeColumn: true
                )
            }
            syncPreferredCompactColumn()
        }
        .onChange(of: recipe?.persistentModelID) {
            if recipe == nil, photo != nil {
                columnVisibility = SplitColumnVisibilityPolicy.revealContent(
                    from: columnVisibility
                )
            }
            syncPreferredCompactColumn()
        }
    }

    init(selection: Binding<Photo?> = .constant(nil)) {
        _photo = selection
    }
}

private extension PhotoNavigationView {
    func applyInitialCompactColumnIfNeeded() {
        guard !hasAppliedInitialCompactColumn else {
            return
        }

        hasAppliedInitialCompactColumn = true
        syncPreferredCompactColumn()
    }

    func syncPreferredCompactColumn() {
        preferredCompactColumn = CompactSplitColumnPolicy.threeColumn(
            hasContentSelection: photo != nil,
            hasDetailSelection: recipe != nil
        )
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    PhotoNavigationView()
}
