import SwiftUI

struct RecipeFormNavigationView: View {
    private let model: RecipeFormModel

    @State private var startsInPlanner: Bool

    var body: some View {
        Group {
            if #available(iOS 26.0, *), startsInPlanner {
                MealPlanningView(model: model) {
                    model.draftSource = nil
                    startsInPlanner = false
                }
                .task {
                    model.activateSnapshotPersistence()
                }
            } else {
                NavigationStack {
                    RecipeFormView(model: model)
                }
            }
        }
        .environment(model.recipe)
    }

    init(model: RecipeFormModel) {
        self.model = model
        _startsInPlanner = State(initialValue: model.draftSource == .mealPlanning)
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @State var model = RecipeFormModel(type: .create)
    RecipeFormNavigationView(model: model)
}

#Preview("Website import entry", traits: .modifier(CookleSampleData())) {
    @Previewable @State var model = RecipeFormModel(type: .create, draftSource: .website)
    RecipeFormNavigationView(model: model)
}

#Preview("Photo text import entry", traits: .modifier(CookleSampleData())) {
    @Previewable @State var model = RecipeFormModel(type: .create, draftSource: .photo)
    RecipeFormNavigationView(model: model)
}
