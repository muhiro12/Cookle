@testable import CookleLibrary
import Foundation
import Testing

@MainActor
struct CookleRecordsDocumentTests {
    typealias Store = CookleDataImportTestStore

    @Test
    func records_keep_source_order_and_shared_references_without_payloads() async throws {
        let source = Store()
        let recipe = try source.recipe(
            "Soup",
            photos: [Store.photo("second"), Store.photo("first"), Store.photo("second")]
        )
        _ = try Photo.create(context: source.context, photoData: Store.photo("unattached"))
        let second = try #require(recipe.orderedPhotos.first)
        let reference = PhotoObject.restore(
            context: source.context,
            photo: second,
            order: 1,
            createdTimestamp: .now,
            modifiedTimestamp: .now
        )
        _ = Recipe.create(context: source.context, content: .init(name: "Stew", photos: [reference]))
        try source.context.save()
        let package = try await DataMaintenanceOperations.archivePackage(
            from: source.context,
            includingPhotoData: false
        )
        #expect(package.photoFiles.isEmpty)
        let json = try DataMaintenanceOperations.validatedRecords(from: package.manifestData)
        let archive = try DataMaintenanceOperations.validatedArchive(from: package)
        for records in [json, archive] {
            #expect(records.omitsPhotoData)
            #expect(records.photos.isEmpty)
            #expect(records.omittedPhotoIDs.count == 3)
            let soup = try #require(records.recipes.first { $0.name == "Soup" })
            let stew = try #require(records.recipes.first { $0.name == "Stew" })
            #expect(soup.photos.map(\.order) == [1, 2, 3])
            #expect(soup.photos.first?.photoID == stew.photos.first?.photoID)
            #expect(soup.photos.first?.photoID == soup.photos.last?.photoID)
            #expect(Set(soup.photos.map(\.photoID)).count == 2)
        }
        try await verifyRecordsValidation(source: source, package: package)
    }

    private func verifyRecordsValidation(source: Store, package: CookleDataArchivePackage) async throws {
        let full = try await DataMaintenanceOperations.archivePackage(from: source.context)
        #expect(throws: CookleDataArchivePackageError.self) {
            try DataMaintenanceOperations.validatedRecords(from: full.manifestData)
        }
        #expect(throws: CookleDataArchivePackageError.self) {
            try DataMaintenanceOperations.validatedArchive(from: .init(
                manifestData: package.manifestData,
                photoFiles: full.photoFiles
            ))
        }
        var fields = try #require(JSONSerialization.jsonObject(with: package.manifestData) as? [String: Any])
        #expect(fields["format"] as? String == "com.muhiro12.Cookle.records")
        fields["photoIDs"] = []
        let broken = try JSONSerialization.data(withJSONObject: fields)
        #expect(throws: CookleDataArchiveService.ArchiveError.self) {
            try DataMaintenanceOperations.validatedRecords(from: broken)
        }
    }

    @Test(arguments: [true, false])
    func omitted_images_preserve_current_photo_rows_even_with_zero_source_photos(sourceHasPhoto: Bool) async throws {
        let source = Store()
        try source.recipe("Soup", steps: ["Imported"], photos: sourceHasPhoto ? [Store.photo("source")] : [])
        try source.recipe("New", photos: [Store.photo("new")])
        try source.context.save()
        let package = try await DataMaintenanceOperations.archivePackage(
            from: source.context,
            includingPhotoData: false
        )
        let archive = try DataMaintenanceOperations.validatedRecords(from: package.manifestData)
        let target = Store()
        let current = try target.recipe("Soup", photos: [Store.photo("first"), Store.photo("second")])
        try target.context.save()
        let rows = current.orderedPhotoObjects.map(\.persistentModelID)
        let review = try target.review(of: archive)
        #expect(review.recipeConflicts.first?.backup.omittedPhotoCount == (sourceHasPhoto ? 1 : 0))
        #expect(throws: CookleDataImportError.replacementRequiresCompleteArchive) {
            try DataMaintenanceOperations.replaceAllData(with: archive, context: target.context)
        }
        let result = try DataMaintenanceOperations.importArchive(
            archive,
            review: review,
            selections: .updatingMatchingData(for: review),
            context: target.context
        )
        #expect(result.addedPhotoCount == 0)
        #expect(current.steps == ["Imported"])
        #expect(current.orderedPhotoObjects.map(\.persistentModelID) == rows)
        #expect(current.orderedPhotos.map(\.data) == [Data("first".utf8), Data("second".utf8)])
        let added = try #require(try target.recipes(named: "New").first)
        #expect(added.orderedPhotos.isEmpty)
        #expect(try target.count(PhotoObject.self) == 2)
        #expect(try target.review(of: archive).unchangedRecipeCount == 2)
    }

    @Test
    func keeping_both_preserves_current_photos_and_adds_a_separate_recipe_without_images() async throws {
        let source = Store()
        try source.recipe("Soup", note: "File")
        try source.context.save()
        let package = try await DataMaintenanceOperations.archivePackage(
            from: source.context,
            includingPhotoData: false
        )
        let archive = try DataMaintenanceOperations.validatedArchive(from: package)
        let target = Store()
        let original = try target.recipe("Soup", photos: [Store.photo("local")])
        try target.context.save()
        let review = try target.review(of: archive)
        let conflict = try #require(review.recipeConflicts.first)
        #expect(archive.omittedPhotoIDs.isEmpty)
        #expect(throws: CookleDataImportError.replacementRequiresCompleteArchive) {
            try DataMaintenanceOperations.replaceAllData(with: archive, context: target.context)
        }
        _ = try DataMaintenanceOperations.importArchive(
            archive,
            review: review,
            selections: .init(recipeChoices: [conflict.id: .keepBoth]),
            context: target.context
        )
        let copy = try #require(try target.recipes(named: "Soup").first { $0.note == "File" })
        #expect(copy.orderedPhotos.isEmpty)
        #expect(original.orderedPhotos.map(\.data) == [Data("local".utf8)])
    }
}
