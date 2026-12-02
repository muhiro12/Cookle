import Foundation
import SwiftData

/// An isolated sample store and its ordered selection targets.
@preconcurrency
@MainActor
public struct CookleSampleStore {
    /// Owns the memory-only fixture data for this run.
    public let container: ModelContainer
    /// Recipes in fixture order, starting with the primary recipe for the profile.
    public let recipes: [Recipe]
    /// Diaries from newest to oldest.
    public let diaries: [Diary]

    private let recipesByID: [SampleRecipeID: Recipe]

    /// Creates a fresh CloudKit-disabled store and saves only its fixture records.
    /// Missing photo assets are omitted. Pass a locale to pin the sample content language.
    public static func make(
        baseDate: Date,
        profile: CookleSampleProfile = .ordinary,
        calendar: Calendar = .current,
        locale: Locale? = nil,
        photoData: [SamplePhotoAsset: Data] = [:]
    ) throws -> Self {
        let schema = Schema(versionedSchema: CookleMigrationPlan.currentSchema)
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            groupContainer: .none,
            cloudKitDatabase: .none
        )
        let modelContainer = try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
        let context = modelContainer.mainContext
        context.autosaveEnabled = false
        let records = try CookleSampleSeed.insert(
            profile: profile,
            context: context,
            reference: .init(date: baseDate, calendar: calendar, locale: locale),
            photoData: photoData
        )
        // Navigation should only receive models with permanent store identifiers.
        try context.save()
        context.autosaveEnabled = true
        return .init(
            container: modelContainer,
            recipes: records.recipes,
            diaries: records.diaries,
            recipesByID: records.recipesByID
        )
    }

    /// Looks up a canonical recipe by its fixture identity in this store.
    public func recipe(for id: SampleRecipeID) -> Recipe? {
        recipesByID[id]
    }
}
