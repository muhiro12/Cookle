import MHUI
import SwiftUI

/// Rows for selection lists using MHUI content chrome.
struct CookleSelectionRows<Content: View>: View {
    @Environment(\.mhPresentation)
    private var presentation

    @ViewBuilder let content: () -> Content

    var body: some View {
        switch presentation {
        case .automatic:
            MHContainerContent(content: content)
        case .plain:
            // Native grouping with a themed row background hides the iPad selection fill.
            content()
        }
    }
}
