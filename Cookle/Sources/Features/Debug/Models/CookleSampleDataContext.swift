import Foundation

@MainActor
enum CookleSampleDataContext {
    static func makeSharedContext(profile: CookleSampleProfile = .ordinary) -> CookleAppAssembly {
        let samples = makeSamples(profile: profile, baseDate: .now)
        return CookleAppAssemblyFactory.preview(modelContainer: samples.container)
    }

    #if DEBUG
    /// Builds an isolated in-memory assembly for App Store screenshots.
    static func makeCaptureContext() -> CookleAppAssembly {
        let baseDate = CookleCaptureConfiguration.baseDate
        let samples = makeSamples(
            profile: CookleCaptureConfiguration.profile,
            baseDate: baseDate,
            photoDirectoryURL: CookleCaptureConfiguration.photoDirectoryURL
        )
        let assembly = CookleAppAssemblyFactory.capture(modelContainer: samples.container)
        CookleCaptureConfiguration.screen.apply(
            to: assembly.navigationModel,
            cookingSessionStore: assembly.cookingSessionStore,
            primaryRecipe: samples.recipe(for: .spaghettiCarbonara),
            diaries: samples.diaries,
            baseDate: baseDate
        )
        return assembly
    }
    #endif

    private static func makeSamples(
        profile: CookleSampleProfile,
        baseDate: Date,
        photoDirectoryURL: URL? = nil
    ) -> CookleSampleStore {
        do {
            return try .make(
                baseDate: baseDate,
                profile: profile,
                photoData: profile == .empty ? [:] : CookleSamplePhotos.load(directoryURL: photoDirectoryURL)
            )
        } catch {
            fatalError("Failed to create Cookle sample data context: \(error.localizedDescription)")
        }
    }
}
