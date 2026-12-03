import CookleLibrary
import SwiftUI

@available(iOS 26.0, *)
struct RecipeProcessingMethodView: View {
    @Binding var method: RecipeProcessingMethod
    let source: RecipeDraftSource
    let isLoading: Bool
    var usesPlanningLibrary = false

    var body: some View {
        VStack(alignment: .leading) {
            if #available(iOS 27.0, *) {
                Picker("Process Using", selection: $method) {
                    Text("This Device").tag(RecipeProcessingMethod.onDevice)
                    if source == .mealPlanning, RecipeProcessingMethod.privateCloudCompute.unavailableReason == nil {
                        Text("Private Cloud Compute (Recommended)").tag(RecipeProcessingMethod.privateCloudCompute)
                    } else {
                        Text("Private Cloud Compute").tag(RecipeProcessingMethod.privateCloudCompute)
                    }
                }
                .pickerStyle(.menu)
                .disabled(isLoading)
            }
            if method == .privateCloudCompute {
                if source == .mealPlanning {
                    Text("Private Cloud Compute may better follow your preferences as you revise a meal plan.")
                }
                privacyNotice
            } else if source == .mealPlanning {
                Text("With this option, your conversation is processed on this device.")
            }
            if !isLoading, let reason = source.unavailableReason(for: method) {
                Text(reason.localizedDescription)
            } else if method.isApproachingLimit {
                Text("Private Cloud Compute is nearing its daily usage limit.")
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }

    @ViewBuilder private var privacyNotice: some View {
        if source == .mealPlanning, usesPlanningLibrary {
            Text(
                """
                Sending shares this conversation, selected recipe details, and recent meals \
                with Apple’s Private Cloud Compute.
                """
            )
        } else if source == .mealPlanning {
            Text("Sending a message shares this conversation with Apple’s Private Cloud Compute.")
        } else if source == .generation {
            Text("Creating a draft sends your recipe request to Apple’s Private Cloud Compute.")
        } else {
            Text(
                """
                The recipe text shown here is sent to Apple’s Private Cloud Compute when you create the draft.
                """
            )
        }
    }
}
