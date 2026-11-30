import SwiftUI

enum RecipeDraftSource: CaseIterable, Identifiable {
    case text
    case photo
    case website
    case generation
    case mealPlanning

    var id: Self {
        self
    }

    var recommendedMethod: RecipeProcessingMethod {
        if #available(iOS 27.0, *), self == .generation {
            return .privateCloudCompute
        }
        if #available(iOS 27.0, *), self == .mealPlanning,
           RecipeProcessingMethod.privateCloudCompute.unavailableReason == nil {
            return .privateCloudCompute
        }
        return .onDevice
    }

    var isAvailable: Bool {
        switch self {
        case .generation, .mealPlanning:
            if #available(iOS 26.0, *) {
                RecipeProcessingMethod.onDevice.isModelAvailable
                    || RecipeProcessingMethod.privateCloudCompute.isModelAvailable
            } else {
                false
            }
        case .text,
             .photo,
             .website:
            true
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .mealPlanning:
            "Plan a Meal"
        case .generation:
            "Create Recipe Draft with AI"
        case .text:
            "Import from Text"
        case .photo:
            "Read Recipe from Photo"
        case .website:
            "Import from Website"
        }
    }

    var systemImage: String {
        switch self {
        case .mealPlanning:
            "bubble.left.and.bubble.right"
        case .generation:
            "sparkles"
        case .text:
            "text.alignleft"
        case .photo:
            "text.viewfinder"
        case .website:
            "link"
        }
    }

    @available(iOS 26.0, *)
    func unavailableReason(for method: RecipeProcessingMethod) -> RecipeModelInferenceError? {
        // Import can still extract source-grounded fields locally without the model.
        if self != .generation, self != .mealPlanning, method == .onDevice {
            return nil
        }
        return method.unavailableReason
    }
}
