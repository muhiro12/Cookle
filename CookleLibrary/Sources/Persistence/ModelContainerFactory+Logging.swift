import Foundation
import MHPlatformCore
import SwiftData

extension ModelContainerFactory {
    struct StoreValidationSnapshotContext {
        let currentContainer: ModelContainer
        let legacyURL: URL
        let currentStoreURL: URL
        let cloudKitDatabase: ModelConfiguration.CloudKitDatabase
        let fileManager: FileManager
        let validationStartedAt: TimeInterval
    }
}

private extension ModelContainerFactory {
    struct StoreEntityCounts: Equatable {
        let recipeCount: Int
        let diaryCount: Int
        let categoryCount: Int
        let ingredientCount: Int
        let photoCount: Int

        var summary: String {
            [
                "recipe=\(recipeCount)",
                "diary=\(diaryCount)",
                "category=\(categoryCount)",
                "ingredient=\(ingredientCount)",
                "photo=\(photoCount)"
            ]
            .joined(separator: "|")
        }
    }

    static func countSummary(
        in context: ModelContext
    ) throws -> StoreEntityCounts {
        try .init(
            recipeCount: count(in: context, Recipe.self),
            diaryCount: count(in: context, Diary.self),
            categoryCount: count(in: context, Category.self),
            ingredientCount: count(in: context, Ingredient.self),
            photoCount: count(in: context, Photo.self)
        )
    }

    static func count<Model: PersistentModel>(
        in context: ModelContext,
        _: Model.Type
    ) throws -> Int {
        let fetchDescriptor: FetchDescriptor<Model> = .init()
        return try context.fetchCount(fetchDescriptor)
    }
}

extension ModelContainerFactory {
    static func prepareStoreFilesIfNeeded(
        fileManager: FileManager,
        legacyURL: URL,
        currentURL: URL,
        cloudKitDatabase: ModelConfiguration.CloudKitDatabase,
        logger: MHLogger?
    ) throws -> DatabaseMigrator.MigrationOutcome {
        logRelocationPlanIfNeeded(
            fileManager: fileManager,
            legacyURL: legacyURL,
            currentURL: currentURL,
            cloudKitDatabase: cloudKitDatabase,
            logger: logger
        )

        try protectPopulatedDestination(
            fileManager: fileManager,
            legacyURL: legacyURL,
            currentURL: currentURL
        )

        return try DatabaseMigrator.migrateStoreFilesIfNeeded(
            fileManager: fileManager,
            legacyURL: legacyURL,
            currentURL: currentURL
        ) { currentStoreURL, _ in
            try validateMigratedDataBeforeDeletingLegacyIfNeeded(
                currentStoreURL: currentStoreURL,
                cloudKitDatabase: cloudKitDatabase,
                legacyURL: legacyURL,
                fileManager: .default,
                logger: logger
            )
        }
    }

    static func cleanupLegacyStoreFilesIfNeeded(
        fileManager: FileManager,
        legacyURL: URL,
        currentURL: URL
    ) throws -> DatabaseMigrator.LegacyCleanupOutcome {
        try DatabaseMigrator.removeLegacyStoreFilesIfNeeded(
            fileManager: fileManager,
            legacyURL: legacyURL,
            currentURL: currentURL
        )
    }

    static func logMigrationOutcome(
        _ outcome: DatabaseMigrator.MigrationOutcome,
        fileManager: FileManager,
        legacyURL: URL,
        currentURL: URL,
        logger: MHLogger?
    ) {
        guard let logger else {
            return
        }

        switch outcome {
        case let .migrated(
            copiedFileNames: copiedFileNames,
            removedCurrentFileNames: removedCurrentFileNames
        ):
            var metadata = storeStateMetadata(
                fileManager: fileManager,
                legacyURL: legacyURL,
                currentURL: currentURL
            )
            metadata["migration_outcome"] = "migrated"
            metadata["copied_file_count"] = copiedFileNames.count.description
            metadata["removed_current_file_count"] = removedCurrentFileNames.count.description
            logger.warning(
                "store migration copied legacy files",
                metadata: metadata
            )
        case .skipped(let reason):
            logger.notice(
                "store migration skipped",
                metadata: [
                    "migration_outcome": "skipped",
                    "skip_reason": skipReasonValue(reason)
                ]
            )
        }
    }

    static func logCleanupOutcome(
        _ outcome: DatabaseMigrator.LegacyCleanupOutcome,
        fileManager: FileManager,
        legacyURL: URL,
        currentURL: URL,
        logger: MHLogger?
    ) {
        guard let logger else {
            return
        }

        switch outcome {
        case .removed(let fileNames):
            var metadata = storeStateMetadata(
                fileManager: fileManager,
                legacyURL: legacyURL,
                currentURL: currentURL
            )
            metadata["cleanup_outcome"] = "removed"
            metadata["removed_file_count"] = fileNames.count.description
            logger.warning(
                "legacy store cleanup removed files",
                metadata: metadata
            )
        case .skipped(let reason):
            logger.notice(
                "legacy store cleanup skipped",
                metadata: [
                    "cleanup_outcome": "skipped",
                    "skip_reason": skipReasonValue(reason)
                ]
            )
        }
    }

    static func logValidationSnapshot(
        _ context: StoreValidationSnapshotContext,
        logger: MHLogger?
    ) {
        guard let logger else {
            return
        }

        var metadata = storeStateMetadata(
            fileManager: context.fileManager,
            legacyURL: context.legacyURL,
            currentURL: context.currentStoreURL
        )
        metadata["cloudkit_database"] = String(
            describing: context.cloudKitDatabase
        )
        metadata["duration_ms"] = durationMilliseconds(
            since: context.validationStartedAt
        ).description

        let currentCounts = attachCurrentCounts(
            to: &metadata,
            currentContainer: context.currentContainer
        )
        attachLegacyCounts(
            to: &metadata,
            legacyURL: context.legacyURL,
            currentCounts: currentCounts
        )

        logger.warning(
            validationSnapshotMessage(metadata: metadata),
            metadata: metadata
        )
    }

    static func storeStateMetadata(
        fileManager: FileManager,
        legacyURL: URL,
        currentURL: URL
    ) -> [String: String] {
        [
            "legacy_store_file_count": storeFileCount(fileManager: fileManager, storeURL: legacyURL).description,
            "current_store_file_count": storeFileCount(fileManager: fileManager, storeURL: currentURL).description
        ]
    }

    private static func attachCurrentCounts(
        to metadata: inout [String: String],
        currentContainer: ModelContainer
    ) -> StoreEntityCounts? {
        do {
            let currentCounts = try countSummary(
                in: .init(currentContainer)
            )
            metadata["current_counts"] = currentCounts.summary
            return currentCounts
        } catch {
            metadata["current_counts_error_domain"] = (error as NSError).domain
            metadata["current_counts_error_code"] = (error as NSError).code.description
            return nil
        }
    }
}

private extension ModelContainerFactory {
    static func attachLegacyCounts(
        to metadata: inout [String: String],
        legacyURL: URL,
        currentCounts: StoreEntityCounts?
    ) {
        do {
            let legacyContainer = try makeReadOnlyContainer(url: legacyURL)
            let legacyCounts = try countSummary(
                in: .init(legacyContainer)
            )
            metadata["legacy_counts"] = legacyCounts.summary
            if let currentCounts {
                metadata["counts_match"] = (currentCounts == legacyCounts).description
            }
        } catch {
            metadata["legacy_counts_error_domain"] = (error as NSError).domain
            metadata["legacy_counts_error_code"] = (error as NSError).code.description
        }
    }

    static func validationSnapshotMessage(
        metadata: [String: String]
    ) -> String {
        if metadata["counts_match"] == true.description {
            return "store migration validation snapshot"
        }
        if metadata["counts_match"] == false.description {
            return "store migration validation counts changed"
        }
        return "store migration validation snapshot"
    }

    static func logRelocationPlanIfNeeded(
        fileManager: FileManager,
        legacyURL: URL,
        currentURL: URL,
        cloudKitDatabase: ModelConfiguration.CloudKitDatabase,
        logger: MHLogger?
    ) {
        guard let logger else {
            return
        }
        guard legacyURL.standardizedFileURL != currentURL.standardizedFileURL else {
            return
        }
        guard fileManager.fileExists(atPath: legacyURL.path) else {
            return
        }

        var metadata = storeStateMetadata(
            fileManager: fileManager,
            legacyURL: legacyURL,
            currentURL: currentURL
        )
        metadata["cloudkit_database"] = String(
            describing: cloudKitDatabase
        )
        logger.warning(
            "store migration requires relocation",
            metadata: metadata
        )
    }

    static func skipReasonValue(
        _ reason: DatabaseMigrator.MigrationSkipReason
    ) -> String {
        switch reason {
        case .sameLocation:
            "same_location"
        case .missingLegacyStore:
            "missing_legacy_store"
        case .missingCurrentStore:
            "missing_current_store"
        }
    }

    static func storeFileCount(fileManager: FileManager, storeURL: URL) -> Int {
        let directoryURL = storeURL.deletingLastPathComponent()
        let baseName = storeURL.lastPathComponent
        guard fileManager.fileExists(atPath: directoryURL.path) else {
            return .zero
        }

        let fileNames = (try? fileManager.contentsOfDirectory(
            atPath: directoryURL.path
        ))?
        .filter { fileName in
            fileName == baseName || fileName.hasPrefix(baseName + "-")
        }
        ?? []

        return fileNames.count
    }
}
