import CookleLibrary
import SwiftUI

@available(iOS 26.0, macOS 26.0, *)
struct RecipeProcessingMethodAvailabilityNotice: View {
    let method: RecipeProcessingMethod
    let status: RecipeProcessingAvailability.Status

    var body: some View {
        switch status {
        case .unsupported, .available:
            EmptyView()
        case .unavailable where method == .onDevice:
            Text("This device is currently unavailable for AI processing.")
        case .quotaApproaching:
            Text("Private Cloud Compute is nearing its daily usage limit.")
        case .unavailable, .quotaReached:
            if let reason = status.unavailableReason(for: method) {
                Text(reason.localizedDescription)
            }
        }
    }
}
