import SwiftData
import SwiftUI

struct EditTagButton<T: Tag>: View {
    @Environment(T.self)
    private var tag

    let action: () -> Void

    var body: some View {
        Button("Edit \(tag.value)", systemImage: "pencil.line", action: action)
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var ingredients: [Ingredient]
    EditTagButton<Ingredient> {
        // Preview only.
    }
    .environment(ingredients[0])
}
