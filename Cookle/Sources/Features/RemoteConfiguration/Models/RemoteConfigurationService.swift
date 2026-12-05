import CookleLibrary
import Foundation
import MHPlatform
import Observation

@MainActor
@Observable
final class RemoteConfigurationService {
    typealias AnnouncementResponse = MHRemoteConfigResponse<MHRemoteConfigSection<MHAnnouncementFeed>>

    let announcements: CookleAnnouncements
    let updates: RemoteUpdateOperations
    private let announcementTask: Task<Void, Never>?
    private let logger: MHLogger

    var isUpdateRequired: Bool {
        updates.decision == .updateRequired
    }

    init(
        updates: RemoteUpdateOperations,
        logger: MHLogger,
        responses: AsyncStream<AnnouncementResponse>? = nil
    ) {
        announcements = .init(preferences: responses == nil ? nil : .init())
        self.updates = updates
        self.logger = logger
        announcementTask = responses.map { [announcements] responses in
            Task {
                for await response in responses {
                    announcements.receive(response)
                }
            }
        }
    }

    func visibleAnnouncements() -> [MHAnnouncement] {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        return announcements.store.visibleAnnouncements(
            installedVersion: version.flatMap(MHAppVersion.init),
            at: .now,
            appLanguage: Bundle.main.preferredLocalizations.first,
            preferredLanguages: Locale.preferredLanguages
        )
    }

    func load() async {
        do {
            guard let preparation = try await updates.prepare() else {
                return
            }
            let evaluation = preparation.evaluation
            logger.info(
                "remote update evaluated",
                metadata: [
                    "reason": evaluation.reason.rawValue,
                    "revision": evaluation.revision.map(String.init) ?? "none",
                    "policyFreshness": evaluation.policyFreshness.rawValue,
                    "publicationFreshness": evaluation.publicationFreshness.rawValue
                ]
            )
            for error in [preparation.restorationError, preparation.refreshError].compactMap(\.self) {
                logger.warning(
                    "remote update evidence could not be refreshed",
                    metadata: ["errorType": String(reflecting: type(of: error))]
                )
            }
        } catch is CancellationError {
            return
        } catch {
            logger.error(
                "remote update preparation failed",
                metadata: ["errorType": String(reflecting: type(of: error))]
            )
        }
    }

    deinit {
        announcementTask?.cancel()
    }
}
