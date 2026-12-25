import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct CookleSampleStoreTests {
    private let baseDate = Date(timeIntervalSince1970: 1_789_344_000)

    @Test
    func emptyProfileCreatesAnIsolatedStore() throws {
        let samples = try CookleSampleStore.make(baseDate: baseDate, profile: .empty)
        let configuration = try #require(samples.container.configurations.first)
        #expect(configuration.isStoredInMemoryOnly)
        #expect(configuration.cloudKitContainerIdentifier == nil)
        #expect(samples.recipes.isEmpty)
        #expect(samples.diaries.isEmpty)
        #expect(CookleSampleProfile.empty.watchRecipe() == nil)
        #expect(try DiagnosticRecordCounts.read(container: samples.container).isEmpty)
    }

    @Test
    func ordinaryProfileKeepsSelectionOrderAndMealLinksAcrossLocales() throws {
        let english = try CookleSampleStore.make(baseDate: baseDate, locale: .init(identifier: "en"))
        let japanese = try CookleSampleStore.make(baseDate: baseDate, locale: .init(identifier: "ja"))
        let firstRecipe = try #require(english.recipes.first)
        let firstDiary = try #require(english.diaries.first)
        #expect(english.recipe(for: .spaghettiCarbonara)?.id == firstRecipe.id)
        #expect(firstRecipe.name == "Spaghetti Carbonara")
        #expect(japanese.recipes.first?.name == "スパゲッティ・カルボナーラ")
        #expect(english.recipes.count == 5)
        #expect(english.diaries.count == 10)
        #expect(firstDiary.date == baseDate)
        #expect(english.diaries.map(\.date) == japanese.diaries.map(\.date))
        #expect(english.recipes.map(\.modifiedTimestamp) == japanese.recipes.map(\.modifiedTimestamp))
        let rows = try #require(firstDiary.objects)
        let lunches = rows.filter { $0.type == .lunch }.sorted()
        #expect(lunches.compactMap { $0.recipe?.id } == english.recipes[2...3].map(\.id))
        let dinner = rows.first { $0.type == .dinner && $0.order == 1 }
        #expect(dinner?.recipe?.id == firstRecipe.id)
        #expect(try DiagnosticRecordCounts.read(container: english.container).diaryObjects == 50)
    }

    @Test
    func suppliedPhotoKeepsItsSlotAndProvenance() throws {
        let photo = Data([42])
        let samples = try CookleSampleStore.make(baseDate: baseDate, photoData: [.spaghettiCarbonara2: photo])
        let recipe = try #require(samples.recipes.first)
        let row = try #require(recipe.photoObjects?.first)
        #expect(row.order == 2)
        #expect(row.photo?.data == photo)
        #expect(row.photo?.source == .imagePlayground)
        #expect(try DiagnosticRecordCounts.read(container: samples.container).photos == 1)
    }

    @Test
    func longCookingProfileMatchesTheWatchSnapshot() throws {
        let locale = Locale(identifier: "ja")
        let samples = try CookleSampleStore.make(baseDate: baseDate, profile: .longText, locale: locale)
        let recipe = try #require(samples.recipes.first)
        let snapshot = try #require(CookleSampleProfile.longText.watchRecipe(updatedAt: baseDate, locale: locale))
        #expect(snapshot.recipeID == "sample-spaghettiCarbonara")
        #expect(snapshot.title == recipe.name)
        #expect(snapshot.steps == recipe.steps)
        #expect(snapshot.note == recipe.note)
        #expect(snapshot.ingredients.count == recipe.ingredientObjects?.count)
        #expect(snapshot.updatedAt == baseDate)
        #expect(recipe.note.contains("\n\n"))
    }

    @Test
    func largeLibraryKeepsTheOrdinaryRecordsAndAddsUniqueRecipes() throws {
        let photo = Data([42])
        let samples = try CookleSampleStore.make(
            baseDate: baseDate,
            profile: .largeLibrary,
            locale: .init(identifier: "en"),
            photoData: [.spaghettiCarbonara1: photo]
        )
        let counts = try DiagnosticRecordCounts.read(container: samples.container)
        #expect(counts.recipes == 505)
        #expect(Set(samples.recipes.map(\.name)).count == counts.recipes)
        #expect(samples.recipes.first?.name == "Spaghetti Carbonara")
        #expect(counts.diaries == 10)
        #expect(counts.photos == 1)
        let original = try #require(samples.recipe(for: .spaghettiCarbonara))
        let variant = try #require(samples.recipes.first { $0.name == "Spaghetti Carbonara 001" })
        #expect(Set(variant.ingredients?.map(\.id) ?? []) == Set(original.ingredients?.map(\.id) ?? []))
        #expect(variant.ingredientObjects?.count == original.ingredientObjects?.count)
    }
}
