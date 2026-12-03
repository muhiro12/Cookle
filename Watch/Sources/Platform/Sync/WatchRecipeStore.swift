import Combine
import Foundation
import WatchConnectivity

/// Receives the iPhone catalog and keeps the last readable copy offline.
@MainActor
final class WatchRecipeStore: NSObject, ObservableObject, WCSessionDelegate {
    @Published private(set) var catalog: RecentRecipeCatalog?

    private let defaults: UserDefaults?
    private let storageKey = CookleUserDefaultsKeys.Standard.recentRecipeCatalog.rawValue

    init(session: WCSession? = WCSession.isSupported() ? .default : nil, defaults: UserDefaults? = .standard) {
        self.defaults = defaults
        super.init()
        // Discard recipe text retained by retired cooking sessions on this Watch.
        defaults?.removeObject(forKey: "C5sY2nWe")
        catalog = defaults?.string(forKey: storageKey).flatMap(RecentRecipeCatalog.decoded(from:))
        session?.delegate = self
        applyReceivedContext(session?.receivedApplicationContext ?? [:])
        session?.activate()
    }

    #if DEBUG
    convenience init(sample: RecentRecipe?) {
        self.init(session: nil, defaults: nil)
        catalog = .bounded(sample.map { [$0] } ?? [], generatedAt: CookleSampleProfile.captureReferenceDate)
    }
    #endif

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith _: WCSessionActivationState,
        error _: (any Error)?
    ) {
        let context = session.receivedApplicationContext.compactMapValues { $0 as? String }
        Task { @MainActor in
            self.applyReceivedContext(
                context
            )
        }
    }

    nonisolated func session(
        _: WCSession,
        didReceiveApplicationContext applicationContext: [String: Any]
    ) {
        let context = applicationContext.compactMapValues { $0 as? String }
        Task { @MainActor in
            self.applyReceivedContext(
                context
            )
        }
    }
}

private extension WatchRecipeStore {
    func applyReceivedContext(_ context: [String: Any]) {
        guard let encoded = context[RecentRecipeCatalog.contextKey] as? String,
              let received = RecentRecipeCatalog.decoded(from: encoded),
              received != catalog else {
            return
        }
        catalog = received
        defaults?.set(encoded, forKey: storageKey)
    }
}
