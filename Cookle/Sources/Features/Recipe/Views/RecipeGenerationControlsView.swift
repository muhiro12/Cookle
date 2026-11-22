import CookleLibrary
import SwiftUI

@available(iOS 26.0, *)
struct RecipeGenerationControlsView: View {
    let isLoading: Bool

    var body: some View {
        RecipeGenerationStatusView(status: .privateCloudCompute)
        if !isLoading, let reason = RecipeProcessingMethod.privateCloudCompute.unavailableReason {
            Text(reason.localizedDescription)
                .font(.footnote)
                .foregroundStyle(.secondary)
        } else if RecipeProcessingMethod.privateCloudCompute.isApproachingLimit {
            Text("Private Cloud Compute is nearing its daily usage limit.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
