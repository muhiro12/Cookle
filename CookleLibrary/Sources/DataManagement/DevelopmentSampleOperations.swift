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

    private static var developmentStoreURL: URL {
        URL.applicationSupportDirectory
            .appending(path: "CookleDevelopment", directoryHint: .isDirectory)
            .appending(path: "default.store")
    }

    /// Opens the local development store and optionally seeds it on first creation.
    public static func openDevelopmentStore(
        automaticallyInsertsSamples: Bool,
        loadPhotoData: () -> [SamplePhotoAsset: Data]
    ) throws -> ModelContainer {
        try openDevelopmentStore(
            at: developmentStoreURL,
            automaticallyInsertsSamples: automaticallyInsertsSamples,
            loadPhotoData: loadPhotoData
        )
    }

    static func openDevelopmentStore(
        at storeURL: URL,
        automaticallyInsertsSamples: Bool,
        loadPhotoData: () -> [SamplePhotoAsset: Data]
    ) throws -> ModelContainer {
        guard let expectedURL = validatedStoreURL(storeURL) else {
            throw SampleError.unsafeStore
        }
        try FileManager.default.createDirectory(
            at: expectedURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let isFirstCreation = !FileManager.default.fileExists(atPath: expectedURL.path)
        let container = try ModelContainerFactory.makeModelContainer(url: expectedURL)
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

    /// Rejects user, shared, in-memory, read-only, and CloudKit-backed configurations.
    public static func allowsMutations(container: ModelContainer) -> Bool {
        allowsMutations(configurations: Array(container.configurations), storeURL: developmentStoreURL)
    }

    static func allowsMutations(configurations: [ModelConfiguration], storeURL: URL) -> Bool {
        guard let expectedURL = validatedStoreURL(storeURL),
              configurations.count == 1,
              let configuration = configurations.first else {
            return false
        }
        return validatedStoreURL(configuration.url) == expectedURL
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
        try insert(context: context, storeURL: developmentStoreURL, baseDate: baseDate, photoData: photoData)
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

    private static func validatedStoreURL(_ storeURL: URL) -> URL? {
        let directory = storeURL.deletingLastPathComponent()
        let expectedDirectory = directory.deletingLastPathComponent()
            .resolvingSymlinksInPath().standardizedFileURL
            .appending(path: directory.lastPathComponent, directoryHint: .isDirectory)
        let expectedURL = expectedDirectory.appending(path: storeURL.lastPathComponent)
        let fileManager = FileManager.default
        // System ancestors can have aliases. The development directory and file cannot redirect.
        guard (try? fileManager.destinationOfSymbolicLink(atPath: directory.path)) == nil,
              (try? fileManager.destinationOfSymbolicLink(atPath: storeURL.path)) == nil,
              directory.resolvingSymlinksInPath().standardizedFileURL.path == expectedDirectory.path,
              storeURL.resolvingSymlinksInPath().standardizedFileURL == expectedURL,
              expectedURL != Database.url.resolvingSymlinksInPath().standardizedFileURL,
              expectedURL != Database.legacyURL.resolvingSymlinksInPath().standardizedFileURL else {
            return nil
        }
        return expectedURL
    }
}
#endif
