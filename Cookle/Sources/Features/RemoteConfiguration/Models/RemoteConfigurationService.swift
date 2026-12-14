import CookleLibrary
import Foundation
import MHPlatform
import Observation
import SwiftData

@MainActor
@Observable
final class RemoteConfigurationService {
    typealias AnnouncementResponse = MHRemoteConfigResponse<MHRemoteConfigSection<MHAnnouncementFeed>>

    let announcements: CookleAnnouncements
    let updates: RemoteUpdateOperations
    private let supportsShareWriter: Bool
    @ObservationIgnored var onAnnouncementsUpdated: (() -> Void)?
    @ObservationIgnored private var announcementTask: Task<Void, Never>?
    private let logger: MHLogger
    @ObservationIgnored private var shareWriter: ShareWriter?
    @ObservationIgnored private var isPreparing = false

    var isUpdateRequired: Bool {
        updates.decision == .updateRequired
    }

    init(
        updates: RemoteUpdateOperations,
        logger: MHLogger,
        responses: AsyncStream<AnnouncementResponse>? = nil,
        supportsShareWriter: Bool = false
    ) {
        announcements = .init(preferences: responses == nil ? nil : .init())
        self.updates = updates
        self.supportsShareWriter = supportsShareWriter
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

    func registerShareWriter(container: ModelContainer) {
        guard supportsShareWriter else {
            return
        }
        do {
            let writer = try ShareWriter(container: container)
            shareWriter = writer
            try writer.publishInitialReadiness()
        } catch {
            logger.warning("The shared recipe writer is not ready")
        }
    }

    func load() async {
        guard !isPreparing else {
            return
        }
        isPreparing = true
        defer { isPreparing = false }
        do {
            // The package retains accepted evidence in memory even after a
            // failed disk write. Pause the separate writer while refreshing,
            // and resume only if the retained file agrees with app state.
            try await shareWriter?.suspend()

            guard let preparation = try await updates.prepare() else {
                return
            }
            let evaluation = preparation.evaluation
            if let shareWriter {
                do {
                    try await shareWriter.resume(ifMatching: evaluation)
                } catch {
                    logger.warning("Shared recipe writes remain paused until update evidence can be retained")
                }
            }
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

@MainActor
private extension RemoteConfigurationService {
    enum ShareWriterRetry {
        private static let milliseconds = 25
        static let wait: Duration = .milliseconds(milliseconds)
    }

    struct ShareWriter {
        let container: ModelContainer
        let access: ShareRecipeStoreAccess
        let installation: String

        init(container: ModelContainer) throws {
            self.container = container
            access = try .production()
            installation = try ShareRecipeStoreAccess.installationIdentity(bundle: .main)
        }

        func publishInitialReadiness() throws {
            let storage = try SharedRemoteUpdateStorage.production(appBundle: .main)
            let digest = try storage.refreshMirror()
            try access.markReady(installation: installation, container: container, policyDigest: digest)
        }

        func suspend() async throws {
            // A save holds the lock only around the synchronous transaction.
            // Wait asynchronously so a short collision cannot skip this refresh.
            while true {
                try Task.checkCancellation()
                do {
                    try access.invalidateReadiness()
                    return
                } catch ShareRecipeStoreAccess.Failure.busy {
                    try await Task.sleep(for: ShareWriterRetry.wait)
                }
            }
        }

        func resume(ifMatching current: MHRemoteUpdateEvaluation) async throws {
            let storage = try SharedRemoteUpdateStorage.production(appBundle: .main)
            let digest = try storage.refreshMirror()
            let controller = try storage.retainedController(appBundle: .main)
            try await controller.restore()
            let retained = await controller.evaluation()
            guard current.revision == retained.revision,
                  current.observation == retained.observation,
                  current.publication == retained.publication,
                  current.decision == retained.decision else {
                throw ShareRecipeStoreAccess.Failure.notPrepared
            }
            try Task.checkCancellation()
            try access.markReady(installation: installation, container: container, policyDigest: digest)
        }
    }
}
