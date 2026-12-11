import CookleLibrary
import Foundation
import MHPlatform

@MainActor
enum CookleRemoteUpdateConfiguration {
    static func makeService(isIsolated: Bool, logger: MHLogger) -> RemoteConfigurationService {
        guard isIsolated == false,
              Bundle.main.bundleIdentifier?.contains("playgrounds") == false,
              ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" else {
            return .init(updates: .init(), logger: logger)
        }
        do {
            guard let configurationURL = URL(
                string: SharedRemoteUpdateStorage.configurationURL
            ) else {
                throw URLError(.badURL)
            }
            let (responses, continuation) = AsyncStream<RemoteConfigurationService.AnnouncementResponse>
                .makeStream()
            // Keep the current app's retained update policy when introducing
            // the shared writer. If the handoff fails, preserve the original
            // app-only evidence directory and do not activate sharing.
            let sharedDirectory = try? SharedRemoteUpdateStorage.production().prepareInApp()
            let controller = try MHRemoteUpdateController(
                appStoreID: SharedRemoteUpdateStorage.appStoreID,
                configurationURL: configurationURL,
                storefront: SharedRemoteUpdateStorage.storefront,
                storageDirectory: sharedDirectory
            ) { response in
                continuation.yield(response)
            }
            return .init(
                updates: .init(controller: controller),
                logger: logger,
                responses: responses,
                usesSharedUpdateStorage: sharedDirectory != nil
            )
        } catch {
            logger.error(
                "remote update configuration failed",
                metadata: ["errorType": String(reflecting: type(of: error))]
            )
            return .init(updates: .init(), logger: logger)
        }
    }
}
