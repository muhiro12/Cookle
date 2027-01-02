import SwiftData
import SwiftUI

struct CookleMCPResultView: View {
    enum Result {
        case recipes([Recipe])
        case diary(Diary?)
    }

    private static let minimumWidth: CGFloat = 380
    private static let minimumHeight: CGFloat = 300

    let result: Result

    var body: some View {
        List {
            switch result {
            case .recipes(let recipes):
                recipeRows(recipes)
            case .diary(let diary):
                diaryRows(diary)
            }
        }
        .frame(minWidth: Self.minimumWidth, minHeight: Self.minimumHeight)
    }

    @ViewBuilder
    private func recipeRows(_ recipes: [Recipe]) -> some View {
        if recipes.isEmpty {
            Text("Not Found")
        }
        ForEach(recipes) { recipe in
            Section {
                if let photo = recipe.primaryPhoto {
                    CooklePhotoImage(
                        data: photo.data,
                        identity: .stored(photo.persistentModelID),
                        size: .preview
                    )
                    .frame(height: RecipePreviewLayout.imageHeight)
                    .frame(maxWidth: .infinity)
                }
                RecipeIngredientsSection(linksToIngredients: false)
                RecipeStepsSection()
            } header: {
                Text(recipe.name)
                    .font(.headline)
            }
            .environment(recipe)
        }
    }

    @ViewBuilder
    private func diaryRows(_ diary: Diary?) -> some View {
        if let diary {
            Text(diary.date.formatted(.dateTime.year().month().day().weekday()))
                .font(.headline)
            ForEach(DiaryObjectType.allCases) { type in
                let rows = (diary.objects ?? []).filter { $0.type == type }.sorted()
                if !rows.isEmpty {
                    Section {
                        ForEach(rows) { row in
                            if let recipe = row.recipe {
                                Text(recipe.name)
                            }
                        }
                    } header: {
                        Text(type.title)
                    }
                }
            }
            if !diary.note.isEmpty {
                Section("Note") {
                    Text(diary.note)
                }
            }
        } else {
            Text("Diary not found")
        }
    }
}
