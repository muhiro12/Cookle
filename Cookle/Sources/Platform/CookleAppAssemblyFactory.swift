import Foundation
import MHPlatform
import MHUI
import SwiftData

@MainActor
enum CookleAppAssemblyFactory {
    nonisolated static func prepareLiveModelContainer(
        cloudKitDatabase: ModelConfiguration.CloudKitDatabase,
        logger: MHLogger
    ) throws -> ModelContainer {
        try ModelContainerFactory.appContainer(
            cloudKitDatabase: cloudKitDatabase,
            logger: logger
        )
    }

    static func makeLiveAssembly(
        modelContainer: ModelContainer,
        logging: CookleAppLogging
    ) -> CookleAppAssembly {
        makeAssembly(
            modelContainer: modelContainer,
            nativeAdUnitID: liveAdUnitID,
            logging: logging,
            indexesRecipesInSpotlight: true,
            recordsNotificationUsage: true,
            adsConsent: CookleMonetizationConfiguration.adsConsent
        )
    }

    static func preview(
        modelContainer: ModelContainer
    ) -> CookleAppAssembly {
        // Previews skip `CookleApp.init()`, so they configure the same
        // native appearance before returning their hierarchy.
        MHTheme.standard.configureNativeAppearance()
        return makeAssembly(
            modelContainer: modelContainer,
            nativeAdUnitID: CookleMonetizationConfiguration.nativeAdUnitIDDev,
            logging: .preview(),
            isolatesPlatformServices: true
        )
    }

    #if DEBUG
    static func development(logging: CookleAppLogging) throws -> CookleAppAssembly {
        if CookleCaptureConfiguration.isEnabled {
            return CookleSampleDataContext.makeCaptureContext()
        }
        return try makeAssembly(
            modelContainer: CookleDevelopmentStore.open(),
            nativeAdUnitID: CookleMonetizationConfiguration.nativeAdUnitIDDev,
            logging: logging,
            isolatesPlatformServices: true
        )
    }

    /// Builds a capture assembly without an ad unit so screenshots never contain test ads.
    static func capture(
        modelContainer: ModelContainer
    ) -> CookleAppAssembly {
        makeAssembly(
            modelContainer: modelContainer,
            nativeAdUnitID: nil,
            logging: .preview(),
            isolatesPlatformServices: true,
            recordsNotificationUsage: CookleCaptureConfiguration.usesSuggestionDelivery
        )
    }
    #endif
}

private extension CookleAppAssemblyFactory {
    static var liveAdUnitID: String {
        #if DEBUG
        CookleMonetizationConfiguration.nativeAdUnitIDDev
        #else
        CookleMonetizationConfiguration.nativeAdUnitID
        #endif
    }

    static func makeAssembly(
        modelContainer: ModelContainer,
        nativeAdUnitID: String?,
        logging: CookleAppLogging,
        isolatesPlatformServices: Bool = false,
        indexesRecipesInSpotlight: Bool = false,
        recordsNotificationUsage: Bool = false,
        adsConsent: MHAdsConsentConfiguration? = nil
    ) -> CookleAppAssembly {
        let navigationModel = MainNavigationModel()
        let watchRecipeSyncService = makeWatchRecipeSyncService(
            modelContext: modelContainer.mainContext,
            isIsolated: isolatesPlatformServices
        )
        let services = makeServiceGraph(
            modelContainer: modelContainer,
            navigationModel: navigationModel,
            logging: logging,
            recordsNotificationUsage: recordsNotificationUsage,
            isolatesRemoteUpdates: isolatesPlatformServices
        )
        let bootstrap = makeRuntimeBootstrap(
            configuration: makeRuntimeConfiguration(nativeAdUnitID: nativeAdUnitID, adsConsent: adsConsent),
            services: services
        )
        let notificationService = services.notificationService
        let updates = services.remoteConfigurationService.updates
        return .init(
            modelContainer: modelContainer,
            navigationModel: navigationModel,
            routeNavigator: CookleRouteNavigator(
                navigationModel: navigationModel,
                modelContext: modelContainer.mainContext,
                logger: logging.logger(
                    category: "RouteExecution",
                    source: #fileID
                )
            ),
            services: services,
            watchRecipeSyncService: watchRecipeSyncService,
            recipeSpotlightIndexer: .init(modelContainer: modelContainer, isEnabled: indexesRecipesInSpotlight),
            recipeActionService: makeRecipeActionService(
                notificationService: notificationService,
                updates: updates,
                logging: logging,
                recordRecentRecipe: watchRecipeSyncService.recordOpenedRecipe
            ),
            photoActionService: PhotoActionService(notificationService: notificationService, updates: updates),
            diaryActionService: DiaryActionService(notificationService: notificationService, updates: updates),
            tagActionService: TagActionService(notificationService: notificationService, updates: updates),
            settingsActionService: SettingsActionService(notificationService: notificationService, updates: updates),
            bootstrap: bootstrap
        )
    }

    static func makeRuntimeBootstrap(
        configuration: MHAppConfiguration,
        services: CookleAppServices
    ) -> MHAppRuntimeBootstrap {
        let lifecyclePlan = makeLifecyclePlan(
            remoteConfigurationService: services.remoteConfigurationService,
            notificationService: services.notificationService,
            routePipeline: services.routePipeline
        )
        return .init(
            configuration: configuration,
            routePipeline: services.routePipeline,
            lifecyclePlan: lifecyclePlan
        )
    }

    static func makeRecipeActionService(
        notificationService: NotificationService,
        updates: RemoteUpdateOperations,
        logging: CookleAppLogging,
        recordRecentRecipe: @escaping @MainActor (Recipe) -> Void
    ) -> RecipeActionService {
        .init(
            notificationService: notificationService,
            updates: updates,
            recordRecentRecipe: recordRecentRecipe,
            reviewFlow: makeReviewFlow(
                logging: logging
            ),
            saveLogger: logging.logger(
                category: "RecipeSave",
                source: #fileID
            )
        )
    }

    static func makeWatchRecipeSyncService(
        modelContext: ModelContext,
        isIsolated: Bool
    ) -> WatchRecipeSyncService {
        if isIsolated {
            #if DEBUG
            if CookleCaptureConfiguration.usesWatchSync,
               let defaults = UserDefaults(suiteName: "Cookle.capture.watch") {
                return .init(
                    modelContext: modelContext,
                    userDefaults: defaults
                )
            }
            #endif
            return .init(session: nil)
        }
        return .init(
            modelContext: modelContext
        )
    }

    static func makeServiceGraph(
        modelContainer: ModelContainer,
        navigationModel: MainNavigationModel,
        logging: CookleAppLogging,
        recordsNotificationUsage: Bool,
        isolatesRemoteUpdates: Bool
    ) -> CookleAppServices {
        let updateLogger = logging.logger(category: "RemoteUpdate", source: #fileID)
        let remoteConfigurationService = CookleRemoteUpdateConfiguration.makeService(
            isIsolated: isolatesRemoteUpdates,
            logger: updateLogger
        )
        let routePipeline = MainRouteService.makeRoutePipeline(
            navigationModel: navigationModel,
            modelContext: modelContainer.mainContext,
            logger: logging.logger(
                category: "RouteExecution",
                source: #fileID
            )
        )
        let notificationService = NotificationService(
            modelContainer: modelContainer,
            routeInbox: routePipeline.inbox,
            syncLogger: logging.logger(
                category: "NotificationSync",
                source: #fileID
            ),
            routeLogger: logging.logger(
                category: "NotificationRoute",
                source: #fileID
            ),
            recordsUsage: recordsNotificationUsage
        )
        let tipController = CookleTipController()

        do {
            try tipController.configureIfNeeded()
        } catch {
            assertionFailure(error.localizedDescription)
        }

        return .init(
            logging: logging,
            remoteConfigurationService: remoteConfigurationService,
            notificationService: notificationService,
            tipController: tipController,
            routePipeline: routePipeline
        )
    }

    static func makeReviewFlow(
        logging: CookleAppLogging
    ) -> MHReviewFlow {
        .init(
            policy: CookleReviewPolicy.request,
            logger: logging.logger(
                category: "ReviewFlow",
                source: #fileID
            )
        )
    }

    static func makeRuntimeConfiguration(
        nativeAdUnitID: String?,
        adsConsent: MHAdsConsentConfiguration?
    ) -> MHAppConfiguration {
        .init(
            subscriptionProductIDs: [
                CookleMonetizationConfiguration.subscriptionProductID
            ],
            subscriptionGroupID: CookleMonetizationConfiguration.subscriptionGroupID,
            nativeAdUnitID: nativeAdUnitID,
            showsLicenses: true,
            adsConsent: adsConsent
        )
    }

    static func makeLifecyclePlan<Route: Sendable>(
        remoteConfigurationService: RemoteConfigurationService,
        notificationService: NotificationService,
        routePipeline: MHAppRoutePipeline<Route>
    ) -> MHAppRuntimeLifecyclePlan {
        .init(
            commonTasks: [
                .init(name: "loadRemoteConfiguration") {
                    await remoteConfigurationService.load()
                },
                .init(name: "synchronizeNotifications") {
                    notificationService.scheduleLifecycleSynchronization()
                },
                routePipeline.task(
                    name: "synchronizePendingRoutes"
                )
            ],
            skipFirstActivePhase: true
        )
    }
}
