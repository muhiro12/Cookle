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
    @ObservationIgnored var onAnnouncementsUpdated: (() -> Void)?
    @ObservationIgnored private var announcementTask: Task<Void, Never>?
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
        announcementTask = responses.map { responses in
            Task { [weak self] in
                for await response in responses {
                    self?.announcements.receive(response)
                    self?.onAnnouncementsUpdated?()
                }
            }
        }
    }

    func visibleAnnouncements(at date: Date = .now) -> [MHAnnouncement] {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        return announcements.store.visibleAnnouncements(
            installedVersion: version.flatMap(MHAppVersion.init),
            at: date,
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
