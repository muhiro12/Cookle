import MHPlatformCore

enum CookleDeepLinkCodec {
    static let shared = MHDeepLinkCodec<CookleRoute>(configuration: .strict(
        customScheme: CookleRouteURLDefaults.customScheme,
        universalLinkHost: CookleRouteURLDefaults.universalLinkHost,
        universalLinkPathPrefix: CookleRouteURLDefaults.universalLinkPathPrefix
    ))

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
