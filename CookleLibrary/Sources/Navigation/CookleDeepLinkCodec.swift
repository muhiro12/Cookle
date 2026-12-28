import MHPlatformCore

enum CookleDeepLinkCodec {
    static let shared = MHDeepLinkCodec<CookleRoute>(configuration: .strict(
        customScheme: CookleRouteURLDefaults.customScheme,
        universalLinkHost: CookleRouteURLDefaults.universalLinkHost,
        universalLinkPathPrefix: CookleRouteURLDefaults.universalLinkPathPrefix
    ))

    #if DEBUG
    static let app = MHDeepLinkCodec<CookleRoute>(configuration: .init(
        customScheme: "cookle-debug",
        preferredUniversalLinkHost: "",
        allowedUniversalLinkHosts: [],
        universalLinkPathPrefix: "",
        preferredTransport: .customScheme
    ))
    #else
    static let app = shared
    #endif

    static func compatible(
        host: String = CookleRouteURLDefaults.universalLinkHost,
        allowedUniversalLinkHosts: Set<String> = CookleRouteParser.universalLinkHosts,
        appPathPrefix: String = CookleRouteURLDefaults.universalLinkPathPrefix
    ) -> MHDeepLinkCodec<CookleRoute> {
        .init(configuration: .init(
            customScheme: CookleRouteURLDefaults.customScheme,
            preferredUniversalLinkHost: host,
            allowedUniversalLinkHosts: allowedUniversalLinkHosts,
            universalLinkPathPrefix: appPathPrefix,
            preferredTransport: .universalLink
        ))
    }
}
