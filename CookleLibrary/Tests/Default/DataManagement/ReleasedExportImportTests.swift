@testable import CookleLibrary
import Foundation
import Testing

/// The resource contains the unmodified manifest and payload produced by
/// DataMaintenanceOperations.archivePackage in the Cookle 4.2 tag (7712afbdfb82).
@MainActor
struct ReleasedExportImportTests {
    @Test(arguments: [true, false])
    func the_released_v1_file_imports_into_empty_and_edited_libraries(hasCurrentRecipe: Bool) throws {
        let url = try #require(Bundle.module.url(forResource: "Cookle-4.2", withExtension: "cookle"))
        let photoFilename = "photo-000001.data"
        let photoURL = url.appending(path: "photos").appending(path: photoFilename)
        let package = try CookleDataArchivePackage(
            manifestData: Data(contentsOf: url.appending(path: "manifest.json")),
            photoFiles: [.init(filename: photoFilename, data: Data(contentsOf: photoURL))]
        )
        let archive = try DataMaintenanceOperations.validatedArchive(from: package)
        let store = CookleDataImportTestStore()
        if hasCurrentRecipe {
            let existing = try store.recipe("Soup", note: "Local change")
            existing.recordView(at: .distantPast)
            try store.context.save()
        }
        let review = try store.review(of: archive)
        _ = try DataMaintenanceOperations.importArchive(
            archive,
            review: review,
            selections: .updatingMatchingData(for: review),
            context: store.context
        )
        let soup = try #require(try store.recipes(named: "Soup").first)
        #expect(soup.viewCount == (hasCurrentRecipe ? 1 : 0))
        #expect(soup.lastViewedTimestamp == (hasCurrentRecipe ? .distantPast : soup.createdTimestamp))
        #expect(soup.steps == ["Simmer"])
        #expect(soup.orderedPhotos.map(\.data) == [Data("fixture".utf8)])
        #expect(soup.diaryObjects?.count == 1)
        #expect(try store.review(of: archive).unchangedRecipeCount == 1)
    }
}
