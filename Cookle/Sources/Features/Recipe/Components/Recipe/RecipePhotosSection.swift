//
//  RecipePhotosSection.swift
//  Cookle Playgrounds
//
//  Created by Hiromu Nakano on 9/17/24.
//

import SwiftData
import SwiftUI

struct RecipePhotosSection: View {
    private enum Layout {
        /// Keeps the gallery short enough for ingredients to appear on the
        /// first screen, and fits a typical landscape photo to a narrow width.
        static let photoHeight: CGFloat = 180
    }

    @Environment(Recipe.self)
    private var recipe
    @Environment(RecipeFormPresenter.self)
    private var recipeFormPresenter

    @State private var selectedPhoto: Photo?

    var body: some View {
        let orderedPhotoObjects = recipe.orderedPhotoObjects
        let orderedPhotos = recipe.orderedPhotos

        if orderedPhotos.isEmpty {
            Button {
                recipeFormPresenter.present(
                    .edit,
                    recipe: recipe
                )
            } label: {
                Label("Add Photo", systemImage: "photo.badge.plus")
                    .cookleButtonRowContent()
            }
        } else {
            Section {
                ScrollView(.horizontal) {
                    LazyHStack {
                        if !orderedPhotoObjects.isEmpty {
                            ForEach(orderedPhotoObjects) { photoObject in
                                photoTile(for: photoObject)
                            }
                        } else {
                            ForEach(orderedPhotos) { photo in
                                photoTile(for: photo)
                            }
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .listRowInsets(EdgeInsets())
                .listRowBackground(EmptyView())
            }
            .cookleDetailPresentation(item: $selectedPhoto) { photo in
                PhotoDetailNavigationView(
                    photos: orderedPhotos,
                    initialValue: photo
                )
            }
        }
    }
}

private extension RecipePhotosSection {
    @ViewBuilder
    func photoTile(for photoObject: PhotoObject) -> some View {
        if let photo = photoObject.photo {
            photoTile(for: photo)
        }
    }

    @ViewBuilder
    func photoTile(for photo: Photo) -> some View {
        Button {
            selectedPhoto = photo
        } label: {
            CooklePhotoImage(
                data: photo.data,
                identity: .stored(photo.persistentModelID),
                size: .preview
            )
            .accessibilityLabel(Text("Open Photo"))
            .frame(height: Layout.photoHeight)
        }
        .photoTransfer(photo)
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var recipes: [Recipe]
    List {
        RecipePhotosSection()
            .environment(recipes[0])
    }
}

#Preview("No Photos") {
    if let samples = try? CookleSampleStore.make(baseDate: .now),
       let recipe = samples.recipe(for: .vegetableSoup) {
        NavigationStack {
            RecipePhotosSection()
                .environment(recipe)
                .navigationTitle(recipe.name)
        }
        .cooklePreviewAppAssembly(CookleAppAssemblyFactory.preview(modelContainer: samples.container))
    }
}
