//
//  DiaryView.swift
//  Cookle
//
//  Created by Hiromu Nakano on 2024/04/15.
//

import MHUI
import SwiftData
import SwiftUI

struct DiaryView: View {
    @Environment(Diary.self)
    private var diary

    @Binding private var recipe: Recipe?

    @State private var editingDiary: Diary?

    var body: some View {
        List(selection: $recipe) {
            CookleSelectionRows {
                mealSections
                noteSection
                datesSection
                actionSection
            }
        }
        .mhListChrome(.content)
        .sheet(item: $editingDiary) { diary in
            DiaryFormNavigationView()
                .environment(diary)
        }
        .navigationTitle(diary.date.formatted(.dateTime.year().month().day().weekday()))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                editButton
            }
        }
    }

    @ViewBuilder var mealSections: some View {
        ForEach(DiaryObjectType.allCases) { type in
            let recipes = mealRecipes(for: type)
            if !recipes.isEmpty {
                Section {
                    ForEach(recipes) { rowRecipe in
                        NavigationLink(value: rowRecipe) {
                            RecipeLabel()
                                .labelStyle(.titleAndLargeIcon)
                                .environment(rowRecipe)
                        }
                    }
                } header: {
                    MHSectionHeader(title: Text(type.title))
                }
            }
        }
    }

    @ViewBuilder var noteSection: some View {
        if !diary.note.isEmpty {
            Section {
                Text(diary.note)
            } header: {
                MHSectionHeader("Note")
            }
        }
    }

    var datesSection: some View {
        Section {
            LabeledContent("Created At") {
                Text(diary.createdTimestamp, format: .dateTime.year().month().day())
            }
            .mhKeyValueLayout(.vertical)
            LabeledContent("Updated At") {
                Text(diary.modifiedTimestamp, format: .dateTime.year().month().day())
            }
            .mhKeyValueLayout(.vertical)
        }
    }

    var editButton: some View {
        EditDiaryButton {
            editingDiary = diary
        }
    }

    var actionSection: some View {
        Section {
            editButton
            DeleteDiaryButton()
        }
    }

    init(selection: Binding<Recipe?> = .constant(nil)) {
        _recipe = selection
    }

    func mealRecipes(for type: DiaryObjectType) -> [Recipe] {
        (diary.objects ?? [])
            .filter { object in
                object.type == type
            }
            .sorted()
            .compactMap(\.recipe)
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var diaries: [Diary]
    NavigationStack {
        DiaryView()
            .environment(diaries[0])
    }
}
