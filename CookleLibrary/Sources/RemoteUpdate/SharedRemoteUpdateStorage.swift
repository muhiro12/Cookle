#if os(iOS)
import Foundation
import MHPlatformCore

/// Keeps the app and its share writer on one MHPlatform evidence directory.
/// The first app launch transfers the existing retained cache without
/// reinterpreting a local disk read as a fresh policy response.
public struct SharedRemoteUpdateStorage {
    /// Cookle’s public App Store identifier.
    public static let appStoreID = 6_483_363_226
    /// Owner-managed remote policy endpoint used by both processes.
    public static let configurationURL = "https://raw.githubusercontent.com/muhiro12/MHAppConfig/main/cookle/app.json"
    /// Storefront supplying publication evidence.
    public static let storefront = "jp"

    private let destination: URL
    private let legacy: URL

    private var completionMarker: URL {
        destination.appendingPathComponent(".cookle-shared-policy-v1")
    }

    init(destination: URL, legacy: URL) {
        self.destination = destination
        self.legacy = legacy
    }

    /// Resolves the main app and App Group evidence directories.
    public static func production() throws -> Self {
        let access = try ShareRecipeStoreAccess.production()
        return .init(
            destination: access.coordinationURL.appendingPathComponent("MHRemoteUpdate", isDirectory: true),
            legacy: URL.applicationSupportDirectory.appendingPathComponent("MHRemoteUpdate", isDirectory: true)
        )
    }

    /// App-only; call before constructing a shared controller. If preparation
    /// fails, the app retains its old controller location and sharing stays off.
    public func prepareInApp() throws -> URL {
        let access = try ShareRecipeStoreAccess.production()
        return try access.withExclusiveAccess {
            try prepare()
        }
    }

    func prepare() throws -> URL {
        let manager = FileManager.default
        if manager.fileExists(atPath: destination.path) {
            return try readyDirectory()
        }

        let parent = destination.deletingLastPathComponent()
        try manager.createDirectory(at: parent, withIntermediateDirectories: true)
        let staging = parent.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? manager.removeItem(at: staging) }
        do {
            // Preserve the opaque MHPlatform 1.25 cache tree and timestamps.
            try manager.copyItem(at: legacy, to: staging)
        } catch {
            guard ShareRecipeStoreAccess.isMissing(error) else {
                throw error
            }
            // No prior retained evidence.
            try manager.createDirectory(at: staging, withIntermediateDirectories: false)
        }
        try Data("1".utf8).write(
            to: staging.appendingPathComponent(completionMarker.lastPathComponent),
            options: .atomic
        )
        try manager.moveItem(at: staging, to: destination)
        return try readyDirectory()
    }

    /// Builds a read-only-in-use controller for the app's evidence. Callers
    /// evaluate retained state; only the main app fetches or persists policy.
    public func retainedController(appBundle: Bundle) throws -> MHRemoteUpdateController {
        guard let endpoint = URL(string: Self.configurationURL) else {
            throw ShareRecipeStoreAccess.Failure.unavailable
        }
        return try .init(
            appStoreID: Self.appStoreID,
            configurationURL: endpoint,
            storefront: Self.storefront,
            bundle: appBundle,
            storageDirectory: readyDirectory()
        )
    }

    /// The extension never reads a process-local cache or prepares a new one.
    public func readyDirectory() throws -> URL {
        guard (try? Data(contentsOf: completionMarker)) == Data("1".utf8) else {
            throw ShareRecipeStoreAccess.Failure.notPrepared
        }
        return destination
    }
}
#endif
