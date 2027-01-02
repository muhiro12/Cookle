@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("CookleRouteExecutor")
struct CookleRouteExecutorTests {
    let context: ModelContext = makeTestContext()

    @Test
    func notificationURLResolvesToThePublishedAnnouncementID() throws {
        let id = "recipe #1/2"
        let url = CookleDeepLinkURLBuilder.preferredURL(for: .settingsAnnouncement(id))
        let route = try #require(CookleRouteParser.appRoute(for: url))
        let published = try #require(CookleRouteURLBuilder.universalLinkURL(for: route))
        #expect(CookleRouteParser.parse(url: published) == route)
        let outcome = try CookleRouteExecutor.execute(route: route, context: context)
        guard case .settingsAnnouncement(let resolvedID) = outcome else {
            Issue.record("Expected an announcement destination.")
            return
        }
        #expect(resolvedID == id)
    }

    @Test
    func notificationSettingsURLResolvesToDeliveryPreferences() throws {
        let url = CookleDeepLinkURLBuilder.preferredURL(for: .settingsNotifications)
        let route = try #require(CookleRouteParser.appRoute(for: url))
        let published = try #require(CookleRouteURLBuilder.universalLinkURL(for: route))
        #expect(CookleRouteParser.parse(url: published) == route)
        let outcome = try CookleRouteExecutor.execute(route: route, context: context)
        guard case .settingsNotifications = outcome else {
            Issue.record("Expected notification settings.")
            return
        }
    }

    @Test("Resolves diary date route to diary detail")
    func executeResolvesDiaryDateRoute() throws {
        let calendar = Calendar.current
        let date = try #require(
            calendar.date(
                from: .init(
                    year: 2_026,
                    month: 2,
                    day: 27,
                    hour: 12,
                    minute: 0,
                    second: 0
                )
            )
        )
        let diary = Diary.create(
            context: context,
            content: .init(
                date: date,
                objects: [],
                note: "Note"
            )
        )

        let outcome = try CookleRouteExecutor.execute(
            route: .diaryDate(year: 2_026, month: 2, day: 27),
            context: context
        )

        switch outcome {
        case .diary(let optionalDiary):
            let resolvedDiary = try #require(optionalDiary)
            #expect(
                resolvedDiary.persistentModelID ==
                    diary.persistentModelID
            )
        case .home,
             .photo,
             .recipe,
             .search,
             .settings,
             .settingsSubscription,
             .settingsAnnouncements,
             .settingsAnnouncement,
             .settingsNotifications,
             .settingsLicense,
             .tagCategory,
             .tagIngredient:
            Issue.record("Expected .diary outcome for diary date route.")
        }
    }

    @Test("Falls back to diary list when diary date route has no matching diary")
    func executeFallsBackToDiaryListWhenDiaryNotFound() throws {
        let outcome = try CookleRouteExecutor.execute(
            route: .diaryDate(year: 2_026, month: 2, day: 27),
            context: context
        )

        switch outcome {
        case .diary(let resolvedDiary):
            #expect(resolvedDiary == nil)
        case .home,
             .photo,
             .recipe,
             .search,
             .settings,
             .settingsSubscription,
             .settingsAnnouncements,
             .settingsAnnouncement,
             .settingsNotifications,
             .settingsLicense,
             .tagCategory,
             .tagIngredient:
            Issue.record("Expected .diary fallback outcome when diary is missing.")
        }
    }

    @Test("Resolves recipe detail route to recipe detail")
    func executeResolvesRecipeDetailRoute() throws {
        let recipe = Recipe.create(
            context: context,
            content: .init(
                name: "Pancakes",
                photos: [],
                servingSize: 1,
                cookingTime: 10,
                ingredients: [],
                steps: [],
                categories: [],
                note: ""
            )
        )
        let recipeID = try PersistentModelStableIdentifierCodec.encode(recipe.id)

        let outcome = try CookleRouteExecutor.execute(
            route: .recipeDetail(recipeID),
            context: context
        )

        switch outcome {
        case .recipe(let optionalRecipe):
            let resolvedRecipe = try #require(optionalRecipe)
            #expect(
                resolvedRecipe.persistentModelID ==
                    recipe.persistentModelID
            )
        case .home,
             .diary,
             .photo,
             .search,
             .settings,
             .settingsSubscription,
             .settingsAnnouncements,
             .settingsAnnouncement,
             .settingsNotifications,
             .settingsLicense,
             .tagCategory,
             .tagIngredient:
            Issue.record("Expected .recipe outcome for recipe detail route.")
        }
    }

    @Test("Falls back to recipe list for invalid recipe detail route")
    func executeFallsBackToRecipeListForInvalidRecipeRoute() throws {
        let outcome = try CookleRouteExecutor.execute(
            route: .recipeDetail("invalid"),
            context: context
        )

        switch outcome {
        case .recipe(let resolvedRecipe):
            #expect(resolvedRecipe == nil)
        case .home,
             .diary,
             .photo,
             .search,
             .settings,
             .settingsSubscription,
             .settingsAnnouncements,
             .settingsAnnouncement,
             .settingsNotifications,
             .settingsLicense,
             .tagCategory,
             .tagIngredient:
            Issue.record("Expected .recipe fallback outcome for invalid recipe route.")
        }
    }

    @Test("Returns search outcome for search route")
    func executeReturnsSearchOutcomeForSearchRoute() throws {
        let outcome = try CookleRouteExecutor.execute(
            route: .search(query: "curry"),
            context: context
        )

        switch outcome {
        case .search(let query):
            #expect(query == "curry")
        case .home,
             .diary,
             .photo,
             .recipe,
             .settings,
             .settingsSubscription,
             .settingsAnnouncements,
             .settingsAnnouncement,
             .settingsNotifications,
             .settingsLicense,
             .tagCategory,
             .tagIngredient:
            Issue.record("Expected .search outcome for search route.")
        }
    }

    @Test("Returns settings subscription outcome for settings subscription route")
    func executeReturnsSettingsSubscriptionOutcome() throws {
        let outcome = try CookleRouteExecutor.execute(
            route: .settingsSubscription,
            context: context
        )

        switch outcome {
        case .settingsSubscription:
            break
        case .home,
             .diary,
             .photo,
             .recipe,
             .search,
             .settings,
             .settingsAnnouncements,
             .settingsAnnouncement,
             .settingsNotifications,
             .settingsLicense,
             .tagCategory,
             .tagIngredient:
            Issue.record("Expected .settingsSubscription outcome.")
        }
    }
}
