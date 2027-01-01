import AppIntents
import CookleLibrary
import Foundation
import MHPlatform
import SwiftData
import SwiftUI

@MainActor
@Observable
final class CookleAppBootstrapModel {
    nonisolated private enum StartupConstants {
        static let storeTimeoutSeconds = 2
        static let storeRetryMilliseconds = 50
        static let millisecondsPerSecond: TimeInterval = 1_000
    }

    private(set) var appAssembly: CookleAppAssembly? {
        didSet {
            notificationAppDelegate?.notificationService = appAssembly?.services.notificationService
        }
    }
    private(set) var failureMessage: String?

    let logging: CookleAppLogging
    private let liveStoreLoader = LiveStoreLoader()
    @ObservationIgnored private weak var notificationAppDelegate: CookleNotificationAppDelegate?
    @ObservationIgnored private var loadTask: Task<Void, Never>?

    init(
        logging: CookleAppLogging = .live()
    ) {
        self.logging = logging
    }

    /// Starts synchronously because an App Intent can launch without a scene.
    func start(notificationAppDelegate: CookleNotificationAppDelegate) {
        guard appAssembly == nil, loadTask == nil else {
            return
        }
        self.notificationAppDelegate = notificationAppDelegate
        registerAppIntentDependencies()
        let startupLogger = makeLogger(
            category: "AppStartup"
        )
        logging.recordStartup()

        let startupStartedAt = Date.timeIntervalSinceReferenceDate

        #if DEBUG
        loadDevelopmentAssembly(startupStartedAt: startupStartedAt, startupLogger: startupLogger)
        #else
        // Runs on this thread without a task, so cleanup finishes before
        // the sync preferences are read below to decide how to open the store.
        let preferenceLifecycleStartedAt = Date.timeIntervalSinceReferenceDate
        let lifecycleOutcome = CookleKnownStorageDescriptors.preferenceRegistry.runSynchronously()
        logPreferenceLifecycleOutcome(
            lifecycleOutcome,
            startedAt: preferenceLifecycleStartedAt,
            startupLogger: startupLogger
        )

        let isICloudOn = iCloudSettingForLaunch

        do {
            let modelContainer = try CookleAppAssemblyFactory.prepareLiveModelContainer(
                cloudKitDatabase: isICloudOn ? .automatic : .none,
                logger: makeLogger(category: "StoreMigration")
            )
            installLiveAssembly(
                modelContainer: modelContainer,
                isICloudOn: isICloudOn,
                startupStartedAt: startupStartedAt,
                startupLogger: startupLogger
            )
        } catch ShareRecipeStoreAccess.Failure.busy {
            loadTask = Task { [weak self] in
                await self?.loadAssembly(isICloudOn: isICloudOn)
            }
        } catch {
            handleStartupFailure(error, startupLogger: startupLogger)
        }
        #endif
    }

    /// Recovery is available only before a store has opened successfully.
    func retryStartup() {
        guard appAssembly == nil, loadTask == nil, failureMessage != nil else {
            return
        }

        let isICloudOn = iCloudSettingForLaunch
        failureMessage = nil
        // The app owns recovery even if its scene disappears while opening.
        loadTask = Task { [weak self] in
            await self?.loadAssembly(isICloudOn: isICloudOn)
        }
    }
}

private extension CookleAppBootstrapModel {
    // Serialize opens of the same SQLite store even if a request is cancelled mid-open.
    actor LiveStoreLoader {
        func open(
            cloudKitDatabase: ModelConfiguration.CloudKitDatabase,
            logger: MHLogger
        ) async throws -> ModelContainer {
            let deadline = ContinuousClock.now + .seconds(StartupConstants.storeTimeoutSeconds)
            while true {
                try Task.checkCancellation()
                do {
                    return try CookleAppAssemblyFactory.prepareLiveModelContainer(
                        cloudKitDatabase: cloudKitDatabase,
                        logger: logger
                    )
                } catch ShareRecipeStoreAccess.Failure.busy where ContinuousClock.now < deadline {
                    try await Task.sleep(for: .milliseconds(StartupConstants.storeRetryMilliseconds))
                }
            }
        }
    }

    var iCloudSettingForLaunch: Bool {
        #if DEBUG
        false
        #else
        ICloudSyncOperations.isEnabledAtNextLaunch()
        #endif
    }

    static func durationMilliseconds(
        since startedAt: TimeInterval
    ) -> Int {
        Int(
            (
                Date.timeIntervalSinceReferenceDate
                    - startedAt
            ) * StartupConstants.millisecondsPerSecond
        )
    }

    func loadAssembly(isICloudOn: Bool) async {
        defer {
            loadTask = nil
        }
        guard !Task.isCancelled else {
            return
        }

        let startupLogger = makeLogger(
            category: "AppStartup"
        )
        logging.recordStartup()

        let startupStartedAt = Date.timeIntervalSinceReferenceDate

        #if DEBUG
        loadDevelopmentAssembly(startupStartedAt: startupStartedAt, startupLogger: startupLogger)
        #else
        let cloudKitDatabase: ModelConfiguration.CloudKitDatabase = isICloudOn
            ? .automatic
            : .none

        do {
            let modelContainer = try await loadModelContainer(
                cloudKitDatabase: cloudKitDatabase,
                startupLogger: startupLogger
            )
            try Task.checkCancellation()
            installLiveAssembly(
                modelContainer: modelContainer,
                isICloudOn: isICloudOn,
                startupStartedAt: startupStartedAt,
                startupLogger: startupLogger
            )
        } catch {
            guard !Task.isCancelled else {
                return
            }

            handleStartupFailure(
                error,
                startupLogger: startupLogger
            )
        }
        #endif
    }

    #if DEBUG
    /// DEBUG never falls back to the user store, including after a development-store failure.
    func loadDevelopmentAssembly(
        startupStartedAt: TimeInterval,
        startupLogger: MHLogger
    ) {
        do {
            finalizeStartup(
                assembly: try CookleAppAssemblyFactory.development(logging: logging),
                startupStartedAt: startupStartedAt,
                startupLogger: startupLogger
            )
        } catch {
            handleStartupFailure(error, startupLogger: startupLogger)
        }
    }
    #endif

    func loadModelContainer(
        cloudKitDatabase: ModelConfiguration.CloudKitDatabase,
        startupLogger: MHLogger
    ) async throws -> ModelContainer {
        let storePreparationStartedAt = Date.timeIntervalSinceReferenceDate
        let storeMigrationLogger = makeLogger(
            category: "StoreMigration"
        )
        let modelContainer = try await liveStoreLoader.open(
            cloudKitDatabase: cloudKitDatabase,
            logger: storeMigrationLogger
        )
        startupLogger.notice(
            "store prep finished in \(Self.durationMilliseconds(since: storePreparationStartedAt)) ms"
        )
        return modelContainer
    }

    func logPreferenceLifecycleOutcome(
        _ lifecycleOutcome: MHPreferenceLifecycleOutcome,
        startedAt: TimeInterval,
        startupLogger: MHLogger
    ) {
        let removedKeyCount = lifecycleOutcome.cleanupReports
            .reduce(into: .zero) { count, report in
                count += report.report.removedStorageKeys.count
            }
        var metadata: [String: String] = [
            "removed_key_count": removedKeyCount.description,
            "cleanup_report_count": lifecycleOutcome.cleanupReports.count.description,
            "cleanup_domains": lifecycleOutcome.cleanupReports
                .map(\.domainName)
                .joined(separator: "|"),
            "cleanup_removed_key_counts": lifecycleOutcome.cleanupReports
                .map { report in
                    "\(report.domainName)=\(report.report.removedStorageKeys.count)"
                }
                .joined(separator: "|")
        ]

        let message = "preference lifecycle finished in \(Self.durationMilliseconds(since: startedAt)) ms"
        switch lifecycleOutcome.migrationOutcome {
        case .succeeded:
            metadata["migration_outcome"] = "succeeded"
        case let .failed(error, failedStepID, _, _):
            metadata["migration_outcome"] = "failed"
            metadata["failed_step"] = failedStepID
            metadata["error_domain"] = (error as NSError).domain
            metadata["error_code"] = (error as NSError).code.description
            startupLogger.error(message, metadata: metadata)
            return
        }
        if removedKeyCount > .zero {
            startupLogger.warning(
                message,
                metadata: metadata
            )
            return
        }

        startupLogger.notice(
            message,
            metadata: metadata
        )
    }

    func installLiveAssembly(
        modelContainer: ModelContainer,
        isICloudOn: Bool,
        startupStartedAt: TimeInterval,
        startupLogger: MHLogger
    ) {
        let assembly = makeAssembly(
            modelContainer: modelContainer,
            startupStartedAt: startupStartedAt,
            startupLogger: startupLogger
        )
        finalizeStartup(
            assembly: assembly,
            startupStartedAt: startupStartedAt,
            startupLogger: startupLogger
        )
        startupLogger.notice(
            "iCloud store configuration applied",
            metadata: ["icloud_enabled": isICloudOn.description]
        )
    }

    func makeAssembly(
        modelContainer: ModelContainer,
        startupStartedAt: TimeInterval,
        startupLogger: MHLogger
    ) -> CookleAppAssembly {
        let assembly = CookleAppAssemblyFactory.makeLiveAssembly(
            modelContainer: modelContainer,
            logging: logging
        )
        startupLogger.notice(
            "startup dependencies ready in \(Self.durationMilliseconds(since: startupStartedAt)) ms"
        )
        return assembly
    }

    func finalizeStartup(
        assembly: CookleAppAssembly,
        startupStartedAt: TimeInterval,
        startupLogger: MHLogger
    ) {
        appAssembly = assembly
        #if DEBUG
        if !CookleCaptureConfiguration.isEnabled {
            do {
                let access = try ShareRecipeStoreAccess.production()
                try access.markReady(
                    installation: ShareRecipeStoreAccess.installationIdentity(bundle: .main),
                    container: assembly.modelContainer,
                    policyDigest: nil
                )
            } catch {
                startupLogger.warning("The shared recipe writer is not ready")
            }
            CookleShortcuts.updateAppShortcutParameters()
        }
        #else
        assembly.services.remoteConfigurationService.registerShareWriter(container: assembly.modelContainer)
        CookleShortcuts.updateAppShortcutParameters()
        #endif
        #if os(macOS)
        CookleLocalMCPAccess.shared.configureLiveAssembly(assembly)
        #endif
        startupLogger.notice(
            "startup wiring finished in \(Self.durationMilliseconds(since: startupStartedAt)) ms"
        )
    }

    func handleStartupFailure(
        _ error: Error,
        startupLogger: MHLogger
    ) {
        failureMessage = error.localizedDescription
        startupLogger.error(
            "app startup failed",
            metadata: [
                "error_domain": (error as NSError).domain,
                "error_code": (error as NSError).code.description
            ]
        )
    }

    func makeLogger(
        category: String
    ) -> MHLogger {
        logging.logger(
            category: category,
            source: #fileID
        )
    }

    func registerAppIntentDependencies() {
        let loggingForDependency = logging
        AppDependencyManager.shared.add { loggingForDependency }
        registerAssemblyDependency { assembly in
            assembly.modelContainer
        }
        registerAssemblyDependency { assembly in
            assembly.recipeActionService
        }
        registerAssemblyDependency { assembly in
            assembly.diaryActionService
        }
        registerAssemblyDependency { assembly in
            assembly.tagActionService
        }
        registerAssemblyDependency { assembly in
            assembly.services.routePipeline
        }
    }

    func registerAssemblyDependency<Value: Sendable>(
        _ value: @escaping @MainActor @Sendable (CookleAppAssembly) -> Value
    ) {
        // A registration that captures the container keeps its CloudKit stack
        // alive even while the scene no longer uses it.
        AppDependencyManager.shared.add { @MainActor [weak self] () async throws -> Value in
            if self?.appAssembly == nil {
                await self?.loadTask?.value
            }
            guard let appAssembly = self?.appAssembly else {
                throw CookleMutationWorkflow.MutationError.storeUnavailable
            }
            return value(appAssembly)
        }
    }
}
