import SwiftData
import SwiftUI

struct DeletePhotoButton: View {
    let action: () -> Void

    var body: some View {
        Button("Delete Photo", systemImage: "trash", role: .destructive, action: action)
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var photos: [Photo]
    @Previewable @State var pendingPhoto: Photo?
    DeletePhotoButton {
        pendingPhoto = photos.first
    }
    .photoDeleteConfirmation($pendingPhoto) { _ in
        // The preview has no navigation selection.
    }
}
