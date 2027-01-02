#if DEBUG
import Foundation
import SwiftData

/// Guarded fixture insertion for an explicitly separate, unsynced development store.
@preconcurrency
@MainActor
public enum DevelopmentSampleOperations {
    public enum SampleError: LocalizedError {
        case unsafeStore
        case pendingChanges
        case nonemptyStore

        public var errorDescription: String? {
            switch self {
            case .unsafeStore:
                "Samples require the separate local development store."
            case .pendingChanges:
                "Finish pending edits before adding samples."
            case .nonemptyStore:
                "Samples can only be added to an empty development store."
            }
        }
    }

    /// Opens the local development store and optionally seeds it on first creation.
    public static func openDevelopmentStore(
        automaticallyInsertsSamples: Bool,
        loadPhotoData: () -> [SamplePhotoAsset: Data]
    ) throws -> ModelContainer {
        #if os(iOS) || os(macOS)
        let access = try ShareRecipeStoreAccess.production()
        return try access.prepareAppStore {
            try openDevelopmentStore(
                at: access.storeURL,
                automaticallyInsertsSamples: automaticallyInsertsSamples,
                loadPhotoData: loadPhotoData
            )
        }
        #else
        throw SampleError.unsafeStore
        #endif
    }

    static func openDevelopmentStore(
        at storeURL: URL,
        automaticallyInsertsSamples: Bool,
        loadPhotoData: () -> [SamplePhotoAsset: Data]
    ) throws -> ModelContainer {
        let directory = storeURL.deletingLastPathComponent()
        let fileManager = FileManager.default
        guard (try? fileManager.destinationOfSymbolicLink(atPath: directory.path)) == nil,
              (try? fileManager.destinationOfSymbolicLink(atPath: storeURL.path)) == nil else {
            throw SampleError.unsafeStore
        }
        try fileManager.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        let isFirstCreation = !fileManager.fileExists(atPath: storeURL.path)
        let container = try ModelContainerFactory.makeModelContainer(url: storeURL)
        // File existence records setup, including deliberate emptiness and failed seeds.
        if isFirstCreation, automaticallyInsertsSamples {
            try insert(
                context: container.mainContext,
                storeURL: storeURL,
                baseDate: .now,
                photoData: loadPhotoData()
            )
        }
        return container
    }

    /// Only the writable, local Debug database supports inspector mutations.
    public static func allowsMutations(container: ModelContainer) -> Bool {
        allowsMutations(configurations: Array(container.configurations), storeURL: Database.url)
    }

    static func allowsMutations(configurations: [ModelConfiguration], storeURL: URL) -> Bool {
        guard configurations.count == 1,
              let configuration = configurations.first else {
            return false
        }
        return configuration.url.standardizedFileURL == storeURL.standardizedFileURL
            && !configuration.isStoredInMemoryOnly
            && configuration.allowsSave
            && configuration.cloudKitContainerIdentifier == nil
            && configuration.groupAppContainerIdentifier == nil
    }

    /// Adds the ordinary fixtures to an empty, isolated on-disk development store.
    public static func insert(
        context: ModelContext,
        baseDate: Date,
        photoData: [SamplePhotoAsset: Data]
    ) throws {
        #if os(iOS) || os(macOS)
        try ShareRecipeStoreAccess.withAppWriteAccess(context: context) {
            try insert(context: context, storeURL: Database.url, baseDate: baseDate, photoData: photoData)
        }
        #else
        throw SampleError.unsafeStore
        #endif
    }

    static func insert(
        context: ModelContext,
        storeURL: URL,
        baseDate: Date,
        photoData: [SamplePhotoAsset: Data]
    ) throws {
        try insert(context: context, storeURL: storeURL) { context in
            _ = try CookleSampleSeed.insert(
                profile: .ordinary,
                context: context,
                reference: .init(date: baseDate, calendar: .current, locale: nil),
                photoData: photoData
            )
        }
    }

    /// The fixture closure must not save. This boundary owns the single commit and rollback.
    static func insert(
        context: ModelContext,
        storeURL: URL,
        create: (ModelContext) throws -> Void
    ) throws {
        guard allowsMutations(configurations: Array(context.container.configurations), storeURL: storeURL) else {
            throw SampleError.unsafeStore
        }
        guard !context.hasChanges else {
            throw SampleError.pendingChanges
        }
        guard try DiagnosticRecordCounts.read(container: context.container).isEmpty else {
            throw SampleError.nonemptyStore
        }
        let wasAutosaveEnabled = context.autosaveEnabled
        context.autosaveEnabled = false
        defer {
            context.autosaveEnabled = wasAutosaveEnabled
        }
        do {
            try create(context)
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
#endif
