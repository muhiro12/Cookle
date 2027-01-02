#if os(iOS)
import Foundation
import OSLog
import SwiftData
import UIKit
import WatchConnectivity

@MainActor
final class WatchRecipeSyncService: NSObject, WCSessionDelegate {
    private static let logger = Logger(subsystem: "Cookle", category: "WatchSync")

    private let modelContext: ModelContext?
    private let session: WCSession?
    private var lastSentCatalog: RecentRecipeCatalog?
    private var saveObserver: (any NSObjectProtocol)?
    private var activationObserver: (any NSObjectProtocol)?

    init(
        modelContext: ModelContext? = nil,
        session: WCSession? = WCSession.isSupported() ? .default : nil
    ) {
        self.modelContext = modelContext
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
        self.session?.activate()
    }

    nonisolated func session(
        _: WCSession,
        activationDidCompleteWith _: WCSessionActivationState,
        error _: (any Error)?
    ) {
        Task { @MainActor in
            self.refreshRecentRecipes(resend: true)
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
            self.refreshRecentRecipes(resend: true)
        }
    }
}

private extension WatchRecipeSyncService {
    func refreshRecentRecipes(resend: Bool = false) {
        if resend {
            lastSentCatalog = nil
        }
        guard let modelContext, let session, canSendContext(with: session) else {
            return
        }
        do {
            let catalog = try WatchRecipeOperations.recentRecipeCatalog(context: modelContext)
            guard catalog.recipes != lastSentCatalog?.recipes,
                  let encoded = catalog.encodedString() else {
                return
            }
            try session.updateApplicationContext([
                RecentRecipeCatalog.contextKey: encoded,
                // Earlier Watches recognize this header and show their update notice.
                "cookingSessionState": #"{"formatVersion":2}"#
            ])
            lastSentCatalog = catalog
        } catch {
            if !isExpectedAvailabilityError(error) {
                Self.logger.error("Could not refresh companion recipes (code: \((error as NSError).code))")
            }
        }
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
#endif
