@testable import CookleLibrary
import Foundation
import Testing

@Suite("CookleRouteURLBuilder")
struct CookleRouteURLBuilderTests {
    @Test(arguments: [
        (CookleRoute.diaryDate(year: 2_026, month: 2, day: 27), "cookle://diary/2026-02-27?"),
        (.recipeDetail("recipe-id"), "cookle://recipe?id=recipe-id"),
        (.photoDetail("photo-id"), "cookle://photo?id=photo-id"),
        (.tag(kind: .category), "cookle://tag/category?"),
        (.tagDetail(kind: .ingredient, id: "ingredient-id"), "cookle://tag/ingredient?id=ingredient-id"),
        (.settingsSubscription, "cookle://settings/subscription?")
    ])
    func buildsCustomSchemeURL(_ route: CookleRoute, expected: String) {
        let url = CookleRouteURLBuilder.customSchemeURL(for: route)
        #expect(url?.absoluteString == expected)
    }

    @Test(arguments: [
        (CookleRoute.search(query: "ramen"), "https://muhiro12.github.io/Cookle/search?q=ramen"),
        (.photo, "https://muhiro12.github.io/Cookle/photo?")
    ])
    func buildsUniversalLink(_ route: CookleRoute, expected: String) {
        let url = CookleRouteURLBuilder.universalLinkURL(
            for: route,
            host: "muhiro12.github.io",
            appPathPrefix: "Cookle"
        )
        #expect(url?.absoluteString == expected)
    }

    @Test
    func buildsLinksWithACustomMultiSegmentPrefix() {
        let url = CookleRouteURLBuilder.universalLinkURL(
            for: .recipe,
            host: "example.com",
            appPathPrefix: "apps/Cookle"
        )
        #expect(url?.absoluteString == "https://example.com/apps/Cookle/recipe?")
    }
}
