import SwiftUI

/// A missing selection is intentional when the selectable column is visible.
/// When the native layout hides that column, offer its native visibility toggle
/// directly instead of requiring a person to locate the sidebar button.
struct SplitContentPlaceholder: View {
    private let title: LocalizedStringKey
    private let systemImage: String
    private let message: LocalizedStringKey?
    private let revealList: (() -> Void)?

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            if let message {
                Text(message)
            } else if revealList == nil {
                Text("Use the sidebar button to choose from the list.")
            }
        } actions: {
            if let revealList {
                Button("Show List", systemImage: "sidebar.left", action: revealList)
            }
        }
    }

    init(
        _ title: LocalizedStringKey,
        systemImage: String = "sidebar.left",
        message: LocalizedStringKey? = nil,
        revealList: (() -> Void)? = nil
    ) {
        self.title = title
        self.systemImage = systemImage
        self.message = message
        self.revealList = revealList
    }
}

#Preview {
    SplitContentPlaceholder("Nothing Selected")
}
