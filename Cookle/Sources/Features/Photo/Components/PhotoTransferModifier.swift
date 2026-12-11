import SwiftUI

private struct PhotoTransferModifier: ViewModifier {
    private enum Layout {
        static let dragPreviewSize: CGFloat = 120
    }

    let photo: Photo
    let onDelete: (() -> Void)?

    func body(content: Content) -> some View {
        content
            .draggable(PhotoShareItem(data: photo.data)) {
                CooklePhotoImage(
                    data: photo.data,
                    identity: .stored(photo.persistentModelID),
                    size: .thumbnail
                )
                .frame(width: Layout.dragPreviewSize, height: Layout.dragPreviewSize)
            }
            .contextMenu {
                SharePhotoButton(data: photo.data)
                if let onDelete {
                    DeletePhotoButton(action: onDelete)
                }
            }
    }
}

extension View {
    func photoTransfer(
        _ photo: Photo,
        onDelete: (() -> Void)? = nil
    ) -> some View {
        modifier(PhotoTransferModifier(photo: photo, onDelete: onDelete))
    }
}
