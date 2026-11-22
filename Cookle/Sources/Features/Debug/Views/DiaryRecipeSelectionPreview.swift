import SwiftData
import SwiftUI

#if DEBUG
struct DiaryRecipeSelectionPreview: View {
    static let assembly = CookleSampleDataContext.makeSharedContext()

    @Query(.recipes(.all))
    private var recipes: [Recipe]

    let selectedCount: Int

    var body: some View {
        NavigationStack {
            DiaryFormRecipeListView(
                selection: .constant(Set(recipes.prefix(selectedCount))),
                type: .dinner
            )
        }
    }
}

#endif
