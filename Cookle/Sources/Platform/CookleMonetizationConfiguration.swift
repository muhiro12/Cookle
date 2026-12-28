import Foundation
import MHPlatform
#if DEBUG
import MHAppRuntimeAds
import MHAppRuntimeLicenses
import SwiftUI
#endif

enum CookleMonetizationConfiguration {
    #if DEBUG
    static let usesStoreKit = ProcessInfo.processInfo.environment["COOKLE_LOCAL_STOREKIT"] == "1"
    #else
    static let usesStoreKit = true
    #endif

    // These production identifiers are public app configuration, not credentials.
    static let subscriptionProductIDs = usesStoreKit ? ["com.muhiro12.Cookle.subscriptions.monthly"] : []
    static let subscriptionGroupID = usesStoreKit ? "21496211" : nil
    static let nativeAdUnitID = "ca-app-pub-2619807738023307/3246767710"
    static let nativeAdUnitIDDev = "ca-app-pub-3940256099942544/3986624511"

    /// Runs Google's consent flow before live ads start. DEBUG builds can
    /// simulate a regulated region by setting
    /// `COOKLE_ADS_CONSENT_DEBUG_GEOGRAPHY` to `eea`, `regulatedUSState`,
    /// or `other`.
    static var adsConsent: MHAdsConsentConfiguration {
        #if DEBUG
        .init(
            debugGeography: ProcessInfo.processInfo
                .environment["COOKLE_ADS_CONSENT_DEBUG_GEOGRAPHY"]
                .flatMap(MHAdsConsentConfiguration.DebugGeography.init(rawValue:))
        )
        #else
        .init()
        #endif
    }

    @MainActor
    static func makeRuntime(configuration: MHAppConfiguration) -> MHAppRuntime {
        #if DEBUG
        if !usesStoreKit {
            let ads = MHAppRuntimeAdsBundle(configuration: configuration)
            let licenses = MHAppRuntimeLicensesBundle(configuration: configuration)
            return .init(
                configuration: configuration,
                preferenceStore: .init(),
                startStore: { receive in receive([]) },
                subscriptionSectionFactory: .init {
                    Text("Use the Cookle StoreKit scheme to test subscriptions.")
                },
                startAds: ads.startAds,
                nativeAdFactory: ads.nativeAdFactory,
                licensesFactory: licenses.licensesFactory,
                adsConsent: ads.adsConsent
            )
        }
        #endif
        return .init(configuration: configuration)
    }
}
