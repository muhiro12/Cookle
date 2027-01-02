import CookleLibrary
import SwiftUI

@available(iOS 26.0, macOS 26.0, *)
struct RecipeProcessingMethodView: View {
    @Binding var method: RecipeProcessingMethod?
    let source: RecipeDraftSource
    let isLoading: Bool
    var usesPlanningLibrary = false

    var body: some View {
        let availability = source.processingAvailability
        VStack(alignment: .leading) {
            if method != nil || availability.recommendedMethod != nil,
               availability.supportedMethods.count > 1 || method == nil {
                methodPicker(availability)
            }
            if method == .privateCloudCompute {
                if source == .mealPlanning {
                    Text("Private Cloud Compute may better follow your preferences as you revise a meal plan.")
                }
                privacyNotice
            } else if method == .onDevice, source == .mealPlanning {
                Text("With this option, your conversation is processed on this device.")
            }
            if !isLoading {
                availabilityNotices(availability)
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
    }

    private var guardedSelection: Binding<RecipeProcessingMethod?> {
        .init(
            get: { method },
            set: { candidate in
                // Recheck a menu choice in case the model or quota changed while the menu was open.
                guard source.processingAvailability.canSelect(candidate, isLoading: isLoading) else {
                    return
                }
                method = candidate
            }
        )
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

    private func methodPicker(_ availability: RecipeProcessingAvailability) -> some View {
        Picker("Process Using", selection: guardedSelection) {
            if method == nil {
                Text("Choose a Processing Method")
                    .tag(nil as RecipeProcessingMethod?)
                    .disabled(true)
            }
            ForEach(availability.supportedMethods, id: \.self) { candidate in
                methodLabel(candidate, availability: availability)
                    .tag(Optional(candidate))
                    .disabled(!availability.isUsable(candidate))
            }
        }
        .pickerStyle(.menu)
        .disabled(isLoading || availability.recommendedMethod == nil)
    }

    @ViewBuilder
    private func availabilityNotices(_ availability: RecipeProcessingAvailability) -> some View {
        ForEach(availability.supportedMethods, id: \.self) { candidate in
            RecipeProcessingMethodAvailabilityNotice(
                method: candidate,
                status: availability.status(for: candidate)
            )
        }
        if availability.recommendedMethod == nil {
            Text("No processing method is currently available. Your input is kept. Try again later.")
        } else if !availability.isUsable(method) {
            Text("Choose an available processing method or try again later. Your input is kept.")
        }
    }

    @ViewBuilder
    private func methodLabel(
        _ candidate: RecipeProcessingMethod,
        availability: RecipeProcessingAvailability
    ) -> some View {
        switch candidate {
        case .onDevice:
            Text("This Device")
        case .privateCloudCompute:
            if source == .mealPlanning, availability.recommendedMethod == candidate {
                Text("Private Cloud Compute (Recommended)")
            } else {
                Text("Private Cloud Compute")
            }
        }
    }
}
