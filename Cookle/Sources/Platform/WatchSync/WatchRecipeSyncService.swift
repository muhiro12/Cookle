import Foundation
import MHPlatform
import OSLog
import SwiftData
import UIKit
import WatchConnectivity

@MainActor
final class WatchRecipeSyncService: NSObject, WCSessionDelegate {
    private static let logger = Logger(subsystem: "Cookle", category: "WatchSync")

    private let modelContext: ModelContext?
    private let userDefaults: UserDefaults
    private let recentRecipeIDsKey: String
    private let session: WCSession?
    private var recentRecipeCatalog: RecentRecipeCatalog?
    private var saveObserver: (any NSObjectProtocol)?
    private var activationObserver: (any NSObjectProtocol)?

    init(
        modelContext: ModelContext? = nil,
        userDefaults: UserDefaults = .standard,
        recentRecipeIDsKey: String = MHPreferenceDescriptors().recentRecipeIDs.storageKey,
        session: WCSession? = WCSession.isSupported() ? .default : nil
    ) {
        self.modelContext = modelContext
        self.userDefaults = userDefaults
        self.recentRecipeIDsKey = recentRecipeIDsKey
        self.session = session
        super.init()
        self.session?.delegate = self
        if let modelContext {
            saveObserver = NotificationCenter.default.addObserver(
                forName: ModelContext.didSave,
                object: modelContext,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.refreshRecentRecipes()
                }
            }
        }
        activationObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refreshRecentRecipes()
            }
        }
        refreshRecentRecipes(sends: false)
        self.session?.activate()
    }

    nonisolated func session(
        _: WCSession,
        activationDidCompleteWith _: WCSessionActivationState,
        error _: (any Error)?
    ) {
        Task { @MainActor in
            self.refreshRecentRecipes(sends: false)
            // Retry the latest composed context after every activation.
            self.sendContext()
        }
    }

    nonisolated func sessionDidBecomeInactive(
        _: WCSession
    ) {
        // No-op. The iOS app reactivates in `sessionDidDeactivate`.
    }

    nonisolated func sessionDidDeactivate(
        _ session: WCSession
    ) {
        session.activate()
    }

    nonisolated func sessionWatchStateDidChange(
        _: WCSession
    ) {
        Task { @MainActor in
            // A newly installed or paired Watch app has not received the
            // current context, and content-based refreshes would not resend it.
            self.sendContext()
        }
    }

    /// Moves an opened recipe to the front of the recent list sent to Watch.
    func recordOpenedRecipe(
        _ recipe: Recipe
    ) {
        guard modelContext != nil else {
            return
        }
        var history = storedHistory()
        history.recordOpened(
            WatchRecipeOperations.recentRecipeID(for: recipe)
        )
        storeHistory(history)
        refreshRecentRecipes()
    }

    /// Rebuilds the recent recipe catalog from current recipes so edits and
    /// deletions reach Watch. An empty catalog is sent as authoritative.
    func refreshRecentRecipes(
        sends: Bool = true
    ) {
        guard let modelContext else {
            return
        }
        do {
            let result = try WatchRecipeOperations.recentRecipeCatalog(
                history: storedHistory(),
                context: modelContext
            )
            storeHistory(result.history)
            let previousRecipes = recentRecipeCatalog?.recipes
            recentRecipeCatalog = result.catalog
            if sends,
               previousRecipes != result.catalog.recipes {
                sendContext()
            }
        } catch {
            Self.logger.error("Could not refresh companion recipes")
        }
    }

    func sendContext() {
        guard let encodedCatalog = recentRecipeCatalog?.encodedString(),
              let session,
              canSendContext(
                with: session
              ) else {
            return
        }

        do {
            try session.updateApplicationContext(
                [
                    RecentRecipeCatalog.contextKey: encodedCatalog,
                    // Earlier Watches recognize this header and show their update notice.
                    "cookingSessionState": #"{"formatVersion":2}"#
                ]
            )
        } catch {
            guard isExpectedAvailabilityError(
                error
            ) == false else {
                return
            }

            Self.logger.error("Companion context delivery failed (code: \((error as NSError).code))")
        }
    }
}

private extension WatchRecipeSyncService {
    func storedHistory() -> RecentRecipeHistory {
        let recipeIDs = userDefaults.string(
            forKey: recentRecipeIDsKey
        )
        .flatMap { value in
            try? JSONDecoder().decode(
                [String].self,
                from: Data(value.utf8)
            )
        }
        return .init(
            recipeIDs: recipeIDs ?? []
        )
    }

    func storeHistory(
        _ history: RecentRecipeHistory
    ) {
        guard let data = try? JSONEncoder().encode(history.recipeIDs),
              let value = String(bytes: data, encoding: .utf8) else {
            return
        }
        userDefaults.set(
            value,
            forKey: recentRecipeIDsKey
        )
    }

    func canSendContext(
        with session: WCSession
    ) -> Bool {
        session.activationState == .activated
            && session.isPaired
            && session.isWatchAppInstalled
    }

    func isExpectedAvailabilityError(
        _ error: Error
    ) -> Bool {
        guard let wcError = error as? WCError else {
            return false
        }

        switch wcError.code {
        case .deliveryFailed,
             .deviceNotPaired,
             .notReachable,
             .sessionNotActivated,
             .watchAppNotInstalled:
            return true
        default:
            return false
        }
    }
}
