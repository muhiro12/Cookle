@testable import CookleLibrary
import Foundation
import Testing

@Suite("CookleRouteParser")
struct CookleRouteParserTests {
    @Test(arguments: [
        ("cookle://home", CookleRoute.home),
        ("cookle://diary", .diary),
        ("cookle://diary/2026-02-27", .diaryDate(year: 2_026, month: 2, day: 27)),
        ("cookle://recipe?id=recipe-id", .recipeDetail("recipe-id")),
        ("cookle://search?q=soup", .search(query: "soup")),
        ("cookle://photo?id=photo-id", .photoDetail("photo-id")),
        ("cookle://tag/category?id=category-id", .tagDetail(kind: .category, id: "category-id")),
        ("cookle://tag/ingredient", .tag(kind: .ingredient)),
        ("cookle://settings/announcements", .settingsAnnouncements),
        ("cookle://settings/announcements?id=hello%20world", .settingsAnnouncement("hello world")),
        ("cookle://settings/notifications", .settingsNotifications),
        ("cookle://settings/subscription", .settingsSubscription),
        ("https://muhiro12.github.io/Cookle/recipe?id=recipe-id", .recipeDetail("recipe-id")),
        (
            "https://muhiro12.github.io/Cookle/tag/category?id=category-id",
            .tagDetail(kind: .category, id: "category-id")
        ),
        ("https://muhiro12.github.io/diary/2026-02-27", .diaryDate(year: 2_026, month: 2, day: 27)),
        ("cookle://", .home),
        ("https://muhiro12.github.io/Cookle", .home)
    ])
    func parsesSupportedURL(_ address: String, expected: CookleRoute) throws {
        let url = try #require(URL(string: address))
        #expect(CookleRouteParser.parse(url: url) == expected)
    }

    @Test(arguments: [
        "https://example.com/Cookle/recipe",
        "cookle://widget/diary",
        "cookle://diary/2026-02-31",
        "cookle://recipe/extra?id=recipe-id",
        "cookle://recipe?id=",
        "cookle://settings/announcements?id=",
        "cookle://photo?id=",
        "cookle://tag/course?id=tag-id",
        "cookle://tag/category/extra?id=tag-id",
        "cookle://tag/category?id="
    ])
    func rejectsUnsupportedURL(_ address: String) throws {
        let url = try #require(URL(string: address))
        #expect(CookleRouteParser.parse(url: url) == nil)
    }
}
