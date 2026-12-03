import SwiftUI

struct DiaryMealPlanningButton: View {
    @Environment(RecipeFormPresenter.self)
    private var presenter

    var body: some View {
        if #available(iOS 26.0, *), RecipeDraftSource.mealPlanning.isAvailable {
            Button {
                presenter.present(.create, draftSource: .mealPlanning)
            } label: {
                Label(RecipeDraftSource.mealPlanning.title, systemImage: RecipeDraftSource.mealPlanning.systemImage)
            }
        }
    }
}
