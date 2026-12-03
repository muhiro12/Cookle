import Foundation
import SwiftData

extension ModelContainerFactory {
    static func protectPopulatedDestination(
        fileManager: FileManager,
        legacyURL: URL,
        currentURL: URL
    ) throws {
        guard legacyURL.standardizedFileURL != currentURL.standardizedFileURL,
              fileManager.fileExists(atPath: legacyURL.path),
              fileManager.fileExists(atPath: currentURL.path) else {
            return
        }
        // Older widgets could create an empty destination before the app relocated.
        // Only replace a proven-empty store; preserve both copies on conflict or error.
        var openError: (any Error)?
        for version in CookleMigrationPlan.schemas.reversed() {
            let container: ModelContainer
            do {
                container = try ModelContainer(
                    for: .init(versionedSchema: version),
                    configurations: .init(url: currentURL, allowsSave: false, cloudKitDatabase: .none)
                )
            } catch {
                openError = error
                continue
            }
            let context = ModelContext(container)
            for model in version.models where try containsRecords(model, context: context) {
                throw CocoaError(.fileWriteFileExists)
            }
            return
        }
        throw openError ?? CocoaError(.fileReadUnknown)
    }

    private static func containsRecords<Model: PersistentModel>(
        _: Model.Type,
        context: ModelContext
    ) throws -> Bool {
        var descriptor = FetchDescriptor<Model>()
        descriptor.fetchLimit = 1
        return try context.fetchCount(descriptor) > .zero
    }
}
