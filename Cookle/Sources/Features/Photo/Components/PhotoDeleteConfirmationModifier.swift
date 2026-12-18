import SwiftData
import SwiftUI

private struct PhotoDeleteConfirmationModifier: ViewModifier {
    @Environment(\.modelContext)
    private var context
    @Environment(PhotoActionService.self)
    private var photoActionService

    @Binding var pendingPhoto: Photo?
    @State private var isErrorPresented = false
    @State private var errorMessage = ""

    let afterDelete: (PersistentIdentifier) -> Void

    private var isPresented: Binding<Bool> {
        .init {
            pendingPhoto != nil
        } set: { value in
            if !value {
                pendingPhoto = nil
            }
        }
    }

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                Text(PhotoDeleteCopy.title),
                isPresented: isPresented,
                presenting: pendingPhoto
            ) { photo in
                Button("Delete", role: .destructive) {
                    let photoID = photo.persistentModelID
                    Task {
                        do {
                            try await photoActionService.delete(
                                context: context,
                                photo: photo
                            )
                            afterDelete(photoID)
                        } catch {
                            errorMessage = error.localizedDescription
                            isErrorPresented = true
                        }
                    }
                }
                Button("Cancel", role: .cancel) {
                    // Dismisses the confirmation dialog.
                }
            } message: { photo in
                Text(PhotoDeleteCopy.message(for: photo))
            }
            .alert(
                Text("Cannot Delete Photo"),
                isPresented: $isErrorPresented
            ) {
                Button("OK", role: .cancel) {
                    // Dismisses the alert.
                }
            } message: {
                Text(errorMessage)
            }
    }
}

extension View {
    func photoDeleteConfirmation(
        _ pendingPhoto: Binding<Photo?>,
        afterDelete: @escaping (PersistentIdentifier) -> Void
    ) -> some View {
        modifier(
            PhotoDeleteConfirmationModifier(
                pendingPhoto: pendingPhoto,
                afterDelete: afterDelete
            )
        )
    }
}
