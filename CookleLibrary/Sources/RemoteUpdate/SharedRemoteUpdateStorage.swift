#if os(iOS) || os(macOS)
import CryptoKit
import Foundation
import MHPlatformCore

/// Mirrors the containing app's retained policy for read-only extension use.
/// MHPlatform still owns the app-private store and validates the opaque snapshot.
public struct SharedRemoteUpdateStorage {
    /// Cookle’s public App Store identifier.
    public static let appStoreID = 6_483_363_226
    /// Owner-managed remote policy endpoint used by both processes.
    public static let configurationURL = "https://raw.githubusercontent.com/muhiro12/MHAppConfig/main/cookle/app.json"
    /// Storefront supplying publication evidence.
    public static let storefront = "jp"

    private let destination: URL
    private let source: URL
    private let relativeSnapshotPath: String

    init(destination: URL, source: URL, appIdentifier: String) {
        self.destination = destination
        self.source = source
        // MHPlatform's standard controller scopes its cache by app, Store ID and storefront.
        relativeSnapshotPath = "\(appIdentifier)/\(Self.appStoreID)/\(Self.storefront)/snapshot.json"
    }

    /// Resolves the containing app's evidence file and its extension mirror.
    public static func production(appBundle: Bundle) throws -> Self {
        guard let identifier = appBundle.bundleIdentifier else {
            throw ShareRecipeStoreAccess.Failure.unavailable
        }
        let access = try ShareRecipeStoreAccess.production()
        return .init(
            destination: access.coordinationURL.appendingPathComponent("MHRemoteUpdate", isDirectory: true),
            source: URL.applicationSupportDirectory.appendingPathComponent("MHRemoteUpdate", isDirectory: true),
            appIdentifier: identifier
        )
    }

    /// App only. Call with extension writes suspended. An absent source clears a prior mirror.
    public func refreshMirror() throws -> Data? {
        let sourceFile = source.appendingPathComponent(relativeSnapshotPath)
        let mirror = destination.appendingPathComponent(relativeSnapshotPath)
        let data: Data
        do {
            data = try Data(contentsOf: sourceFile)
        } catch {
            guard ShareRecipeStoreAccess.isMissing(error) else {
                throw error
            }
            do {
                try FileManager.default.removeItem(at: mirror)
            } catch {
                guard ShareRecipeStoreAccess.isMissing(error) else { throw error }
            }
            return nil
        }
        try FileManager.default.createDirectory(
            at: mirror.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try data.write(to: mirror, options: .atomic)
        return Data(SHA256.hash(data: data))
    }

    /// A missing or changed published snapshot cannot become permission to edit offline.
    public func validateMirror(digest: Data?) throws {
        do {
            let data = try Data(contentsOf: destination.appendingPathComponent(relativeSnapshotPath))
            guard Data(SHA256.hash(data: data)) == digest else {
                throw ShareRecipeStoreAccess.Failure.notPrepared
            }
        } catch {
            guard digest == nil, ShareRecipeStoreAccess.isMissing(error) else {
                throw ShareRecipeStoreAccess.Failure.notPrepared
            }
        }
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
            storageDirectory: destination
        )
    }
}
#endif
