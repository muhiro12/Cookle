//
//  DiaryFormRecipeListView.swift
//  Cookle Playgrounds
//
//  Created by Hiromu Nakano on 9/30/24.
//

import MHUI
import SwiftData
import SwiftUI

struct DiaryFormRecipeListView: View {
    @Environment(\.dismiss)
    private var dismiss

    @Query(.recipes(.all))
    private var recipes: [Recipe]

    @Binding private var selection: Set<Recipe>

    @State private var temporarySelection = Set<Recipe>()
    @State private var searchText = ""
    @State private var isSearchPresented = false
    @State private var isRegistrationPresented = false

    private let type: DiaryObjectType

    var body: some View {
        contentView
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .scrollDismissesKeyboard(.immediately)
            .environment(\.cookleEditMode, .constant(.active))
            .navigationTitle(type.title)
            .searchable(
                text: $searchText,
                isPresented: $isSearchPresented,
                prompt: Text("Search")
            )
            .cookleDisableTextAutocapitalization()
            .autocorrectionDisabled()
            .sheet(isPresented: $isRegistrationPresented) {
                DiaryRecipeRegistrationView { recipe in
                    temporarySelection.insert(recipe)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cookleBottomActions) {
                    Button("Register New Recipe", systemImage: "document.badge.plus") {
                        isRegistrationPresented = true
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    DoneButton {
                        selection = temporarySelection
                        dismiss()
                    }
                }
            }
    }

    init(selection: Binding<Set<Recipe>>, type: DiaryObjectType) {
        _selection = selection
        _temporarySelection = .init(initialValue: selection.wrappedValue)
        self.type = type
    }
}

private extension DiaryFormRecipeListView {
    @ViewBuilder var contentView: some View {
        if recipes.isEmpty {
            ContentUnavailableView {
                Label("No Recipes Yet", systemImage: "document")
            } description: {
                Text("Add a recipe to start building your collection.")
            }
        } else {
            recipeList
        }
    }

    var recipeList: some View {
        List(selection: selectedRecipeIDs) {
            CookleSelectionRows {
                Section {
                    if selectedRecipes.isEmpty {
                        Text("Choose recipes from the list below.")
                            .foregroundStyle(.secondary)
                    } else {
                        recipeRows(selectedRecipes)
                    }
                } header: {
                    MHSectionHeader("Selected (\(selectedRecipes.count))")
                }

                Section {
                    if candidateRecipes.isEmpty {
                        if searchText.isEmpty {
                            Text("All recipes are selected.")
                                .foregroundStyle(.secondary)
                        } else {
                            Text("No matching recipes.")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        recipeRows(candidateRecipes)
                    }
                } header: {
                    MHSectionHeader("Add Recipes")
                }
            }
        }
        .mhListChrome(.content)
    }

    var selectedRecipeIDs: Binding<Set<PersistentIdentifier>> {
        .init(
            get: {
                Set(temporarySelection.map(\.persistentModelID))
            },
            set: { identifiers in
                temporarySelection = Set(recipes.filter { recipe in
                    identifiers.contains(recipe.persistentModelID)
                })
            }
        )
    }

    var selectedRecipes: [Recipe] {
        recipes.filter { recipe in
            temporarySelection.contains(recipe)
        }
    }

    var candidateRecipes: [Recipe] {
        recipes.filter { recipe in
            guard !temporarySelection.contains(recipe) else {
                return false
            }
            guard !searchText.isEmpty else {
                return true
            }
            return recipe.name.normalizedContains(searchText)
        }
    }

    func recipeRows(_ recipes: [Recipe]) -> some View {
        ForEach(recipes) { recipe in
            RecipeLabel(includesDiaryAndSharingActions: false)
                .labelStyle(.titleAndLargeIcon)
                .tag(recipe.persistentModelID)
                .environment(recipe)
        }
    }
}

#if DEBUG
#Preview("No selection") {
    DiaryRecipeSelectionPreview(selectedCount: 0)
        .cooklePreviewAppAssembly(DiaryRecipeSelectionPreview.assembly)
}

#Preview("Selected recipes") {
    DiaryRecipeSelectionPreview(selectedCount: 2)
        .cooklePreviewAppAssembly(DiaryRecipeSelectionPreview.assembly)
}

#Preview("All selected") {
    DiaryRecipeSelectionPreview(selectedCount: 5)
        .cooklePreviewAppAssembly(DiaryRecipeSelectionPreview.assembly)
}
#endif
