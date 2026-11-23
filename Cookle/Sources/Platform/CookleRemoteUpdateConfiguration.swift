import CookleLibrary
import Foundation
import MHPlatform

@MainActor
enum CookleRemoteUpdateConfiguration {
    private static let appStoreIdentifier = 6_483_363_226

    static func makeService(isIsolated: Bool, logger: MHLogger) -> RemoteConfigurationService {
        guard isIsolated == false,
              Bundle.main.bundleIdentifier?.contains("playgrounds") == false,
              ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" else {
            return .init(updates: .init(), logger: logger)
        }
        do {
            guard let configurationURL = URL(
                string: "https://raw.githubusercontent.com/muhiro12/MHAppConfig/main/cookle/app.json"
            ) else {
                throw URLError(.badURL)
            }
            let (responses, continuation) = AsyncStream<RemoteConfigurationService.AnnouncementResponse>
                .makeStream(bufferingPolicy: .bufferingNewest(1))
            let controller = try MHRemoteUpdateController(
                appStoreID: appStoreIdentifier,
                configurationURL: configurationURL,
                storefront: "jp"
            ) { response in
                continuation.yield(response)
            }
            return .init(updates: .init(controller: controller), logger: logger, responses: responses)
        } catch {
            logger.error(
                "remote update configuration failed",
                metadata: ["errorType": String(reflecting: type(of: error))]
            )
            return .init(updates: .init(), logger: logger)
        }
    }
}
