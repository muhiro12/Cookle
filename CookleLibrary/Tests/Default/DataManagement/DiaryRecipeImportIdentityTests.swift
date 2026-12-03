@testable import CookleLibrary
import SwiftData
import Testing

@MainActor
struct DiaryRecipeImportIdentityTests {
    private typealias Store = CookleDataImportTestStore

    @Test(arguments: [false, true])
    func a_matching_recipe_elsewhere_does_not_make_a_namesake_meal_identical(photos: Bool) async throws {
        let source = Store()
        let beans = try source.recipe("Curry", steps: ["Add beans"])
        source.diary(day: 1, meals: [.init(recipe: beans, type: .dinner)])
        try source.context.save()
        let file = try await DataMaintenanceOperations.archivePackage(from: source.context, includingPhotoData: photos)
        let archive = try DataMaintenanceOperations.validatedArchive(from: file, calendar: Store.calendar)
        let target = Store()
        let chicken = try target.recipe("Curry", steps: ["Add chicken"])
        let other = try target.recipe("Curry", steps: ["Add beans"])
        let day = target.diary(day: 1, meals: [.init(recipe: chicken, type: .dinner)])
        try target.context.save()
        let review = try target.review(of: archive)
        #expect(review.recipeConflicts.isEmpty)
        #expect(review.diaryConflicts.count == 1)
        let summary = try DataMaintenanceOperations.importArchive(
            archive, review: review, selections: .updatingMatchingData(for: review), context: target.context
        )
        #expect(summary.updatedDiaryCount == 1)
        #expect(day.objects?.first?.recipe?.persistentModelID == other.persistentModelID)
    }

    @Test(arguments: CookleDataDiaryImportChoice.allCases)
    func keeping_both_recipes_requires_a_choice_for_the_existing_day(_ dayChoice: CookleDataDiaryImportChoice) throws {
        let source = Store()
        let beans = try source.recipe("Curry", steps: ["Add beans"])
        source.diary(day: 1, meals: [.init(recipe: beans, type: .dinner)])
        let archive = try source.archive()
        let target = Store()
        let chicken = try target.recipe("Curry", steps: ["Add chicken"])
        let day = target.diary(day: 1, meals: [.init(recipe: chicken, type: .dinner)])
        try target.context.save()
        let review = try target.review(of: archive)
        let recipeID = try #require(review.recipeConflicts.first?.id)
        #expect(review.diaryConflicts.isEmpty)
        var choices = CookleDataImportSelections()
        choices.selectRecipe(.keepBoth, for: recipeID, in: review)
        let dayID = try #require(review.diaryConflicts(for: choices.recipeChoices).first?.id)
        #expect(choices.isComplete(for: review) == false)
        #expect(throws: CookleDataImportError.invalidSelections) {
            try DataMaintenanceOperations.importArchive(
                archive, review: review, selections: choices, context: target.context
            )
        }
        #expect(try target.count(Recipe.self) == 1)
        choices.diaryChoices[dayID] = dayChoice
        var revised = choices
        revised.selectRecipe(.keepCurrent(chicken.persistentModelID), for: recipeID, in: review)
        #expect(revised.diaryChoices.isEmpty && revised.isComplete(for: review))
        let summary = try DataMaintenanceOperations.importArchive(
            archive, review: review, selections: choices, context: target.context
        )
        let restored = try #require(target.recipes(named: "Curry").first { $0.steps == ["Add beans"] })
        let linked = (day.objects ?? []).sorted().compactMap { $0.recipe?.persistentModelID }
        #expect(summary.unchangedDiaryCount == 0)
        switch dayChoice {
        case .keepCurrent:
            #expect(linked == [chicken.persistentModelID])
        case .useBackup:
            #expect(linked == [restored.persistentModelID])
        case .combine:
            #expect(linked == [chicken.persistentModelID, restored.persistentModelID])
        }
    }

    @Test
    func refreshed_choices_follow_the_recipe_target_even_when_the_meal_names_stay_the_same() throws {
        let source = Store()
        let fileRecipe = try source.recipe("Curry", note: "Beans")
        source.diary(day: 1, meals: [.init(recipe: fileRecipe, type: .dinner)])
        source.diary(day: 2, meals: [], note: "File")
        let archive = try source.archive()
        let target = Store()
        let original = try target.recipe("Curry", note: "Beans")
        let chicken = try target.recipe("Curry", note: "Chicken")
        let day = target.diary(day: 1, meals: [.init(recipe: chicken, type: .dinner)])
        target.diary(day: 2, meals: [], note: "Current")
        try target.context.save()
        let review = try target.review(of: archive)
        let selections = CookleDataImportSelections.updatingMatchingData(for: review)
        #expect(selections.diaryChoices.count == 2)

        original.update(content: .init(name: "Renamed"))
        try target.recipe("Curry", note: "Beans")
        try target.context.save()
        do {
            _ = try DataMaintenanceOperations.importArchive(
                archive, review: review, selections: selections, context: target.context
            )
            Issue.record("Applying a stale recipe target should require a new review.")
        } catch CookleDataImportError.reviewChanged(let refreshed) {
            let retained = selections.retainingUnchangedChoices(from: review, in: refreshed)
            let unaffected = try #require(refreshed.diaryConflicts.first { $0.backup.note == "File" })
            #expect(retained.diaryChoices == [unaffected.id: .useBackup])
        }
        #expect(target.context.hasChanges == false)
        #expect(day.objects?.first?.recipe?.persistentModelID == chicken.persistentModelID)
    }
}
