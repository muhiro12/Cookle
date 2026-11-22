import CookleLibrary
import SwiftUI

struct RecipeGenerationStatusView: View {
    let status: RecipeGenerationStatus
    var isCompleted = false

    var body: some View {
        Label {
            switch status {
            case .onDevice:
                if isCompleted {
                    Text("Created on This Device")
                } else {
                    Text("This Device")
                }
            case .privateCloudCompute:
                if isCompleted {
                    Text("Created with Private Cloud Compute")
                } else {
                    Text("Private Cloud Compute")
                }
            }
        } icon: {
            Image(systemName: status == .onDevice ? "cpu" : "cloud")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }
}
