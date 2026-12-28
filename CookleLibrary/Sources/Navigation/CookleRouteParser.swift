import Foundation

/// Parses incoming URLs and maps them to app navigation routes.
public enum CookleRouteParser {
    /// Custom URL scheme accepted by the parser.
    public static let customScheme = CookleRouteURLDefaults.customScheme
    /// Universal-link hosts accepted by the parser.
    public static let universalLinkHosts: Set<String> = [
        CookleRouteURLDefaults.universalLinkHost
    ]

    /// Accepts only links intended for this installation.
    public static func appRoute(for url: URL) -> CookleRoute? {
        #if DEBUG
        CookleDeepLinkCodec.app.parse(url)
        #else
        parse(url: url)
        #endif
    }

    /// Parses a URL into a route understood by the app.
    public static func parse(
        url: URL,
        allowedUniversalLinkHosts: Set<String> = universalLinkHosts
    ) -> CookleRoute? {
        // Previously shared URLs can omit the Cookle prefix.
        let codec = CookleDeepLinkCodec.compatible(allowedUniversalLinkHosts: allowedUniversalLinkHosts)
        return codec.parse(url)
    }
}
