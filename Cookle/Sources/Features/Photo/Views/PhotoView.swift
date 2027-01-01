//
//  PhotoView.swift
//
//
//  Created by Hiromu Nakano on 2024/06/26.
//

import MHUI
import SwiftData
import SwiftUI

struct PhotoView: View {
    private enum Layout {
        static let previewImageHeight: CGFloat = 240
    }

    @Environment(Photo.self)
    private var photo

    @Binding private var photoSelection: Photo?
    @Binding private var recipe: Recipe?

    @State private var isPhotoDetailPresented = false
    @State private var pendingPhotoDeletion: Photo?

    var body: some View {
        List(selection: $recipe) {
            CookleSelectionRows {
                previewSection
                recipeSection
                datesSection
                actionSection
            }
        }
        .mhListChrome(.content)
        .navigationTitle(
            PhotoDisplayCopy.title(for: photo)
        )
        .cookleDetailPresentation(isPresented: $isPhotoDetailPresented) {
            PhotoDetailNavigationView(photos: [photo])
        }
    }

    var previewSection: some View {
        Section {
            Button {
                isPhotoDetailPresented = true
            } label: {
                CooklePhotoImage(
                    data: photo.data,
                    identity: .stored(photo.persistentModelID),
                    size: .preview
                )
                .accessibilityLabel(Text("Open Photo"))
                .frame(height: Layout.previewImageHeight)
                .cookleButtonRowContent(alignment: .center)
            }
            .buttonStyle(.plain)
            .photoTransfer(photo)
            .listRowBackground(EmptyView())
        }
    }

    var recipeSection: some View {
        Section {
            if (photo.recipes ?? []).isEmpty {
                Text("Not linked to any recipe.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach((photo.recipes ?? [])) { rowRecipe in
                    NavigationLink(value: rowRecipe) {
                        RecipeLabel()
                            .labelStyle(.titleOnly)
                            .environment(rowRecipe)
                    }
                }
            }
        } header: {
            MHSectionHeader("Recipes")
        }
    }

    var datesSection: some View {
        Section {
            LabeledContent("Created At") {
                Text(photo.createdTimestamp, format: .dateTime.year().month().day())
            }
            .mhKeyValueLayout(.vertical)
            LabeledContent("Updated At") {
                Text(photo.modifiedTimestamp, format: .dateTime.year().month().day())
            }
            .mhKeyValueLayout(.vertical)
        }
    }

    var actionSection: some View {
        Section {
            SharePhotoButton(data: photo.data)
            DeletePhotoButton {
                pendingPhotoDeletion = photo
            }
            .photoDeleteConfirmation($pendingPhotoDeletion) { deletedID in
                if photoSelection?.persistentModelID == deletedID {
                    photoSelection = nil
                }
            }
        }
    }

    init(
        photoSelection: Binding<Photo?> = .constant(nil),
        recipeSelection: Binding<Recipe?> = .constant(nil)
    ) {
        _photoSelection = photoSelection
        _recipe = recipeSelection
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var photos: [Photo]
    PhotoView()
        .environment(photos[0])
}
