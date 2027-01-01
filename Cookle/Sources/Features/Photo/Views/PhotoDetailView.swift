import SwiftData
import SwiftUI

struct PhotoDetailView: View {
    @State private var currentID: Photo.ID?

    private let photos: [Photo]

    var body: some View {
        TabView(selection: $currentID) {
            ForEach(photos) { photo in
                CooklePhotoImage(
                    data: photo.data,
                    identity: .stored(photo.persistentModelID),
                    size: .detail,
                    roundsCorners: false
                )
                .accessibilityLabel(Text("Photo"))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .photoTransfer(photo)
                .tag(photo.id)
            }
        }
        #if os(iOS)
        .tabViewStyle(.page(indexDisplayMode: .never))
        #endif
        .clipped()
        .background {
            Color.black.ignoresSafeArea()
        }
        .toolbar {
            #if os(macOS)
            ToolbarItemGroup {
                Button("Previous", systemImage: "chevron.left") {
                    selectAdjacentPhoto(offset: -1)
                }
                .disabled(currentIndex == nil || currentIndex == photos.indices.first)
                Button("Next", systemImage: "chevron.right") {
                    selectAdjacentPhoto(offset: 1)
                }
                .disabled(currentIndex == nil || currentIndex == photos.indices.last)
            }
            #endif
            ToolbarItem(placement: .cancellationAction) {
                CloseButton()
            }
            ToolbarItem(placement: .primaryAction) {
                if let photo = photos.first(where: { $0.id == currentID }) {
                    SharePhotoButton(data: photo.data)
                }
            }
        }
        .environment(\.colorScheme, .dark)
    }

    #if os(macOS)
    private var currentIndex: Int? {
        photos.firstIndex { $0.id == currentID }
    }

    #endif

    init(photos: [Photo], initialValue: Photo? = nil) {
        self.photos = photos
        self._currentID = .init(initialValue: initialValue?.id ?? photos.first?.id)
    }

    #if os(macOS)
    private func selectAdjacentPhoto(offset: Int) {
        guard let currentIndex else {
            return
        }
        let nextIndex = currentIndex + offset
        guard photos.indices.contains(nextIndex) else {
            return
        }
        currentID = photos[nextIndex].id
    }
    #endif
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var photos: [Photo]
    PhotoDetailNavigationView(photos: photos)
}
