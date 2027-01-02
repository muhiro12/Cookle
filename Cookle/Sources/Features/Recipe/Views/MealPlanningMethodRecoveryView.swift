import CookleLibrary
import SwiftUI

@available(iOS 26.0, macOS 26.0, *)
struct MealPlanningMethodRecoveryView: View {
    let method: RecipeProcessingMethod?
    let availability: RecipeProcessingAvailability
    let onChooseMethod: () -> Void

    var body: some View {
        VStack(alignment: .leading) {
            if let method {
                RecipeProcessingMethodAvailabilityNotice(method: method, status: availability.status(for: method))
                    .foregroundStyle(.secondary)
            }
            if availability.recommendedMethod != nil {
                Text("Choose an available processing method or try again later. Your input is kept.")
                    .foregroundStyle(.secondary)
                Button("Choose a Processing Method", action: onChooseMethod)
            } else {
                Text("No processing method is currently available. Your input is kept. Try again later.")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.footnote)
    }
}
