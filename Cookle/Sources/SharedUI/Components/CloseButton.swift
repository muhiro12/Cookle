import SwiftUI

struct CloseButton: View {
    private let beforeDismiss: (() -> Void)?

    @Environment(\.dismiss)
    private var dismiss

    var body: some View {
        Button {
            beforeDismiss?()
            dismiss()
        } label: {
            Label("Close", systemImage: "xmark")
        }
    }

    init(beforeDismiss: (() -> Void)? = nil) {
        self.beforeDismiss = beforeDismiss
    }
}

#Preview {
    NavigationStack {
        List {
            CloseButton()
        }
        .toolbar {
            ToolbarItem {
                CloseButton()
            }
        }
    }
}
