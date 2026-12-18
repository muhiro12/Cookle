import MHUI
import SwiftUI

struct RecipeTopReturnButton: View {
    let recipeName: String
    let action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            Label {
                VStack(alignment: .leading) {
                    Text("Back to Last Opened")
                        .mhRowTitle()
                    Text(recipeName)
                        .mhRowSupporting()
                        .lineLimit(1)
                }
            } icon: {
                Image(systemName: "clock.arrow.circlepath")
                    .accessibilityHidden(true)
            }
            .cookleButtonRowContent()
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Opens the recipe."))
    }
}
