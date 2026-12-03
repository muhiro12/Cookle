import Foundation

/// A separately identified V1 document so released readers cannot apply missing
/// image bytes as a photo deletion, even when the source library had no photos.
struct CookleRecordsDocument: Codable {
    static let formatIdentifier = "com.muhiro12.Cookle.records"

    let format: String
    let formatVersion: Int
    let schemaVersion: String
    let exportedAt: Date
    let ingredients: [CookleDataArchive.IngredientRecord]
    let categories: [CookleDataArchive.CategoryRecord]
    let photoIDs: [String]
    let recipes: [CookleDataArchive.RecipeRecord]
    let diaries: [CookleDataArchive.DiaryRecord]

    var archive: CookleDataArchive {
        .init(
            scope: .recordsWithoutPhotoData,
            exportedAt: exportedAt,
            ingredients: ingredients,
            categories: categories,
            photos: [],
            recipes: recipes,
            diaries: diaries,
            omittedPhotoIDs: photoIDs
        )
    }

    init(archive: CookleDataArchive) {
        format = Self.formatIdentifier
        formatVersion = CookleDataArchivePackageManifest.currentFormatVersion
        schemaVersion = CookleDataArchiveSchemaVersions.string(for: CookleDataArchiveSchemaVersions.current)
        exportedAt = archive.exportedAt
        ingredients = archive.ingredients
        categories = archive.categories
        photoIDs = archive.omittedPhotoIDs
        recipes = archive.recipes
        diaries = archive.diaries
    }
}
