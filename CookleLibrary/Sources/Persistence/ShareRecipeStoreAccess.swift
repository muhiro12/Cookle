#if os(iOS)
import Darwin
import Foundation
import SwiftData

/// A local writer for an existing, app-prepared store. The app alone performs
/// migration and owns CloudKit mirroring.
public struct ShareRecipeStoreAccess {
    public enum Failure: LocalizedError {
        case unavailable, notPrepared, busy

        public var errorDescription: String? {
            switch self {
            case .unavailable:
                "Cookle’s shared store is unavailable."
            case .notPrepared:
                "Open Cookle first to prepare its library, then try again."
            case .busy:
                "Another Cookle operation is in progress. Try again."
            }
        }
    }

    struct Readiness: Codable, Equatable {
        let installation: String
        let schema: String
        let fileNumber: UInt64
        let authorization: UUID
        let policyDigest: Data?
    }

    let storeURL: URL
    let coordinationURL: URL

    var readinessURL: URL {
        coordinationURL.appendingPathComponent("readiness.json")
    }

    private var currentSchema: String {
        String(describing: CookleMigrationPlan.currentSchema.versionIdentifier)
    }

    /// Resolves the verified App Group location for the live store.
    public static func production() throws -> Self {
        guard let group = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: UserDefaults.appGroupIdentifier
        ) else {
            throw Failure.unavailable
        }
        let store = Database.url
        guard store.standardizedFileURL.path.hasPrefix(group.standardizedFileURL.path + "/") else {
            throw Failure.unavailable
        }
        return .init(
            storeURL: store,
            coordinationURL: group.appendingPathComponent("CookleShareAccess", isDirectory: true)
        )
    }

    /// The same app build and schema must have completed startup before sharing.
    public static func installationIdentity(bundle: Bundle) throws -> String {
        guard let identifier = bundle.bundleIdentifier,
              let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String else {
            throw Failure.unavailable
        }
        return "\(identifier)|\(version)|\(build)"
    }

    static func isMissing(_ error: any Error) -> Bool {
        let failure = error as NSError
        guard failure.domain == NSCocoaErrorDomain else {
            return false
        }
        return failure.code == CocoaError.fileNoSuchFile.rawValue
            || failure.code == CocoaError.fileReadNoSuchFile.rawValue
    }

    /// Serializes canonical app mutations with the separate extension process.
    /// Unrelated development and preview stores keep their existing path.
    public static func withAppWriteAccess<Value>(
        context: ModelContext?,
        _ operation: () throws -> Value
    ) throws -> Value {
        guard let context,
              context.container.configurations.contains(where: { configuration in
                configuration.url.standardizedFileURL == Database.url.standardizedFileURL
              }) else {
            return try operation()
        }
        guard let access = try? production() else {
            // No extension can open an unverified group location.
            return try operation()
        }
        return try access.withExclusiveAccess(operation)
    }

    /// Acquires a nonblocking process lock. Never suspend an asynchronous
    /// operation while owning it, since an extension may be terminated.
    public func withExclusiveAccess<Value>(_ operation: () throws -> Value) throws -> Value {
        try FileManager.default.createDirectory(at: coordinationURL, withIntermediateDirectories: true)
        let lockURL = coordinationURL.appendingPathComponent("writer.lock")
        let descriptor = open(lockURL.path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else {
            throw Failure.unavailable
        }
        defer { close(descriptor) }
        guard flock(descriptor, LOCK_EX | LOCK_NB) == 0 else {
            throw Failure.busy
        }
        defer { flock(descriptor, LOCK_UN) }
        return try operation()
    }

    /// App-only store setup: invalidate the old marker before any migration.
    func prepareAppStore<Value>(_ operation: () throws -> Value) throws -> Value {
        try withExclusiveAccess {
            try removeReadiness()
            return try operation()
        }
    }

    /// Pause extension writes before the app can accept newer evidence.
    public func invalidateReadiness() throws {
        try withExclusiveAccess {
            try removeReadiness()
        }
    }

    private func removeReadiness() throws {
        do {
            try FileManager.default.removeItem(at: readinessURL)
        } catch {
            guard Self.isMissing(error) else {
                throw error
            }
        }
    }

    /// App-only readiness is published after the store and shared update
    /// evidence controller are both installed successfully.
    public func markReady(installation: String, container: ModelContainer, policyDigest: Data?) throws {
        try withExclusiveAccess {
            guard container.configurations.count == 1,
                  container.configurations.first?.url.standardizedFileURL == storeURL.standardizedFileURL else {
                throw Failure.unavailable
            }
            let readiness = Readiness(
                installation: installation,
                schema: currentSchema,
                fileNumber: try currentFileNumber(),
                authorization: .init(),
                policyDigest: policyDigest
            )
            try JSONEncoder().encode(readiness).write(to: readinessURL, options: .atomic)
        }
    }

    /// Captures the readiness generation before the asynchronous policy check.
    public func extensionAuthorization(installation: String) throws -> (generation: UUID, policyDigest: Data?) {
        try withExclusiveAccess {
            let recorded = try readiness(installation: installation)
            return (recorded.authorization, recorded.policyDigest)
        }
    }

    /// Opens a current, initialized store without a migration plan or CloudKit.
    /// A policy refresh or store reinitialization invalidates an older check.
    /// Keeps the fresh context and synchronous save inside the same lock.
    @preconcurrency
    @MainActor
    public func withExtensionWriter<Value>(
        installation: String,
        authorization: UUID,
        _ operation: (ModelContext) throws -> Value
    ) throws -> Value {
        try withExclusiveAccess {
            guard try readiness(installation: installation).authorization == authorization else {
                throw Failure.notPrepared
            }
            // Refuse a store that the current read-only schema cannot open.
            _ = try ModelContainerFactory.makeReadOnlyContainer(url: storeURL)
            let container = try ModelContainer(
                for: .init(versionedSchema: CookleMigrationPlan.currentSchema),
                configurations: .init(url: storeURL, allowsSave: true, cloudKitDatabase: .none)
            )
            let context = ModelContext(container)
            context.autosaveEnabled = false
            return try operation(context)
        }
    }

    private func readiness(installation: String) throws -> Readiness {
        guard let data = try? Data(contentsOf: readinessURL),
              let recorded = try? JSONDecoder().decode(Readiness.self, from: data),
              recorded.installation == installation,
              recorded.schema == currentSchema,
              recorded.fileNumber == (try currentFileNumber()) else {
            throw Failure.notPrepared
        }
        return recorded
    }

    private func currentFileNumber() throws -> UInt64 {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: storeURL.path),
              let fileNumber = attributes[.systemFileNumber] as? UInt64 else {
            throw Failure.notPrepared
        }
        return fileNumber
    }
}
#endif
