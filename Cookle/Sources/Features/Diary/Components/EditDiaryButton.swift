import SwiftUI

struct EditDiaryButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Edit", systemImage: "pencil.line")
        }
    }
}

#Preview {
    EditDiaryButton {
        // Preview only.
    }
}
