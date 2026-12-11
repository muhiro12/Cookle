//
//  PhotoListView.swift
//
//
//  Created by Hiromu Nakano on 2024/06/26.
//

import MHUI
import SwiftData
import SwiftUI

struct PhotoListView: View {
    private enum Layout {
        static let photoGridMinimum: CGFloat = 120
    }

    @Environment(\.cookleSplitSidebarBackground)
    private var sidebarBackground

    @Environment(\.isPresented)
    private var isPresented
    @Environment(\.mhTheme)
    private var theme

    @Query(.photos(.sourceIs(.photosPicker)))
    private var photos: [Photo]
    @Query(.photos(.sourceIs(.imagePlayground)))
    private var imagePlaygrounds: [Photo]

    @Binding private var photo: Photo?
    @State private var pendingPhotoDeletion: Photo?

    var body: some View {
        contentView()
            .cookleTopLevelNavigationChrome("Photos")
            .photoDeleteConfirmation($pendingPhotoDeletion) { deletedID in
                if photo?.persistentModelID == deletedID {
                    photo = nil
                }
            }
            .toolbar {
                if isPresented {
                    ToolbarItem(placement: .cancellationAction) {
                        CloseButton()
                    }
                }
            }
    }

    init(selection: Binding<Photo?> = .constant(nil)) {
        _photo = selection
    }
}

private extension PhotoListView {
    var photoSectionsView: some View {
        VStack(spacing: theme.spacing.section) {
            ForEach(groupedPhotos, id: \.source.rawValue) { group in
                photoSection(for: group)
            }
        }
        .mhScreen(background: sidebarBackground)
    }

    var emptyStateView: some View {
        ContentUnavailableView {
            Label("No Photos Yet", systemImage: "photo.on.rectangle")
        } description: {
            Text("Start a recipe with just a name, then add photos when you are ready.")
        } actions: {
            AddRecipeButton()
        }
        .cookleEmptyState()
    }

    var groupedPhotos: [(source: PhotoSource, photos: [Photo])] {
        [
            (
                source: .photosPicker,
                photos: photos
            ),
            (
                source: .imagePlayground,
                photos: imagePlaygrounds
            )
        ]
        .filter { !$0.photos.isEmpty }
    }

    @ViewBuilder
    func contentView() -> some View {
        if !groupedPhotos.isEmpty {
            photoSectionsView
        } else {
            emptyStateView
        }
    }

    @ViewBuilder
    func photoSection(
        for group: (source: PhotoSource, photos: [Photo])
    ) -> some View {
        LazyVGrid(columns: [.init(.adaptive(minimum: Layout.photoGridMinimum))]) {
            ForEach(group.photos) { photo in
                photoButton(for: photo)
            }
        }
        .mhSection(title: group.source.sectionTitle)
    }

    @ViewBuilder
    func photoButton(for rowPhoto: Photo) -> some View {
        Button {
            $photo.cookleSelectForNavigation(
                rowPhoto
            )
        } label: {
            CooklePhotoImage(
                data: rowPhoto.data,
                identity: .stored(rowPhoto.persistentModelID),
                size: .thumbnail
            )
            .accessibilityLabel(
                Text(
                    PhotoDisplayCopy.title(for: rowPhoto)
                )
            )
            .cookleButtonRowContent(alignment: .center)
        }
        .buttonStyle(.plain)
        .photoTransfer(rowPhoto) {
            pendingPhotoDeletion = rowPhoto
        }
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    NavigationStack {
        PhotoListView()
    }
}

#if DEBUG
#Preview("Empty photo collection") {
    NavigationStack {
        PhotoListView()
    }
    .cooklePreviewAppAssembly(CookleSampleDataContext.makeSharedContext(profile: .empty))
}
#endif
