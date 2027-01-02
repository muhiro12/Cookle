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

    @available(iOS 26.0, macOS 26.0, *)
    var processingAvailability: RecipeProcessingAvailability {
        let purpose: RecipeProcessingAvailability.Purpose = switch self {
        case .generation:
            .generation
        case .mealPlanning:
            .mealPlanning
        case .text, .photo, .website:
            .extraction
        }
        return .init(
            purpose: purpose,
            onDevice: RecipeProcessingMethod.onDevice.modelAvailability,
            privateCloudCompute: RecipeProcessingMethod.privateCloudCompute.modelAvailability
        )
    }

    @available(iOS 26.0, macOS 26.0, *)
    var recommendedMethod: RecipeProcessingMethod? {
        processingAvailability.recommendedMethod
    }

    var isAvailable: Bool {
        switch self {
        case .generation, .mealPlanning:
            if #available(iOS 26.0, macOS 26.0, *) {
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
}
