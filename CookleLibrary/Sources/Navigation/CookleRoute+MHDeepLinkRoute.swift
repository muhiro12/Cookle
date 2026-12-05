import Foundation
import MHPlatformCore

extension CookleRoute: MHDeepLinkRoute {
    private static let dateComponentCount = 3
    private static let yearComponentIndex = 0
    private static let monthComponentIndex = 1
    private static let dayComponentIndex = 2
    private static let yearTextCount = 4
    private static let monthTextCount = 2
    private static let dayTextCount = 2
    private static let settingsRouteComponentLimit = 2
    private static let settingsSubrouteComponentCount = 2
    private static let settingsSubrouteComponentIndex = 1
    private static let minimumDateComponentValue = 1
    private static let maximumYearComponentValue = 9_999
    private static let maximumMonthComponentValue = 12
    private static let maximumDayComponentValue = 31

    public var deepLinkDescriptor: MHDeepLinkDescriptor {
        switch self {
        case .home:
            .init(pathComponents: ["home"])
        case .diary:
            .init(pathComponents: ["diary"])
        case let .diaryDate(year, month, day):
            .init(
                pathComponents: [
                    "diary",
                    String(format: "%04d-%02d-%02d", year, month, day)
                ]
            )
        case .recipe:
            .init(pathComponents: ["recipe"])
        case .recipeDetail(let recipeID):
            .init(
                pathComponents: ["recipe"],
                queryItems: !recipeID.isEmpty ? [
                    .init(name: "id", value: recipeID)
                ] : []
            )
        case .photo:
            .init(pathComponents: ["photo"])
        case .photoDetail(let photoID):
            .init(
                pathComponents: ["photo"],
                queryItems: !photoID.isEmpty ? [
                    .init(name: "id", value: photoID)
                ] : []
            )
        case .tag(let kind):
            .init(pathComponents: ["tag", kind.rawValue])
        case let .tagDetail(kind, tagID):
            .init(
                pathComponents: ["tag", kind.rawValue],
                queryItems: !tagID.isEmpty ? [
                    .init(name: "id", value: tagID)
                ] : []
            )
        case .search(let query):
            .init(
                pathComponents: ["search"],
                queryItems: query?.isEmpty == false ? [
                    .init(name: "q", value: query)
                ] : []
            )
        case .settings:
            .init(pathComponents: ["settings"])
        case .settingsSubscription:
            .init(pathComponents: ["settings", "subscription"])
        case .settingsAnnouncements:
            .init(pathComponents: ["settings", "announcements"])
        case let .settingsAnnouncement(id):
            .init(pathComponents: ["settings", "announcements"], queryItems: [.init(name: "id", value: id)])
        case .settingsNotifications:
            .init(pathComponents: ["settings", "notifications"])
        case .settingsLicense:
            .init(pathComponents: ["settings", "license"])
        }
    }

    public init?(deepLinkDescriptor: MHDeepLinkDescriptor) {
        let pathComponents = deepLinkDescriptor.pathComponents
        let queryItems = deepLinkDescriptor.queryItems

        guard let destination = pathComponents.first?.lowercased() else {
            self = .home
            return
        }

        guard let route = Self.parseRoute(
            destination: destination,
            pathComponents: pathComponents,
            queryItems: queryItems
        ) else {
            return nil
        }
        self = route
    }

    private static func parseRoute(
        destination: String,
        pathComponents: [String],
        queryItems: [URLQueryItem]
    ) -> CookleRoute? {
        switch destination {
        case "home":
            return Self.parseHomeRoute(from: pathComponents)
        case "diary":
            return Self.parseDiaryRoute(
                from: Array(pathComponents.dropFirst())
            )
        case "recipe":
            return Self.parseRecipeRoute(
                from: Array(pathComponents.dropFirst()),
                queryItems: queryItems
            )
        case "photo":
            return Self.parsePhotoRoute(
                from: Array(pathComponents.dropFirst()),
                queryItems: queryItems
            )
        case "tag":
            return Self.parseTagRoute(
                from: Array(pathComponents.dropFirst()),
                queryItems: queryItems
            )
        case "search":
            return Self.parseSearchRoute(
                from: pathComponents,
                queryItems: queryItems
            )
        case "settings":
            return Self.parseSettingsRoute(from: pathComponents, queryItems: queryItems)
        default:
            return nil
        }
    }

    private static func parseHomeRoute(from pathComponents: [String]) -> CookleRoute? {
        guard pathComponents.count == 1 else {
            return nil
        }
        return .home
    }

    private static func parseSettingsRoute(from pathComponents: [String], queryItems: [URLQueryItem]) -> CookleRoute? {
        guard pathComponents.count <= Self.settingsRouteComponentLimit else {
            return nil
        }
        guard pathComponents.count == Self.settingsSubrouteComponentCount else {
            return .settings
        }
        switch pathComponents[Self.settingsSubrouteComponentIndex].lowercased() {
        case "subscription":
            return .settingsSubscription
        case "announcements":
            guard let item = queryItems.first(where: { $0.name == "id" }) else {
                return .settingsAnnouncements
            }
            guard let id = item.value, !id.isEmpty else {
                return nil
            }
            return .settingsAnnouncement(id)
        case "notifications":
            return .settingsNotifications
        case "license":
            return .settingsLicense
        default:
            return nil
        }
    }

    private static func parseDiaryRoute(from segments: [String]) -> CookleRoute? {
        guard segments.count <= 1 else {
            return nil
        }
        guard let dateSegment = segments.first else {
            return .diary
        }
        guard let dateComponents = parseDateRoute(from: dateSegment) else {
            return nil
        }
        guard let year = dateComponents.year,
              let month = dateComponents.month,
              let day = dateComponents.day else {
            return nil
        }
        return .diaryDate(
            year: year,
            month: month,
            day: day
        )
    }

    private static func parseRecipeRoute(
        from segments: [String],
        queryItems: [URLQueryItem]
    ) -> CookleRoute? {
        guard segments.isEmpty else {
            return nil
        }
        guard let recipeID = queryItems.first(where: { queryItem in
            queryItem.name == "id"
        })?.value else {
            return .recipe
        }
        guard !recipeID.isEmpty else {
            return nil
        }
        return .recipeDetail(recipeID)
    }

    private static func parsePhotoRoute(
        from segments: [String],
        queryItems: [URLQueryItem]
    ) -> CookleRoute? {
        guard segments.isEmpty else {
            return nil
        }
        guard let photoID = queryItems.first(where: { queryItem in
            queryItem.name == "id"
        })?.value else {
            return .photo
        }
        guard !photoID.isEmpty else {
            return nil
        }
        return .photoDetail(photoID)
    }

    private static func parseTagRoute(
        from segments: [String],
        queryItems: [URLQueryItem]
    ) -> CookleRoute? {
        guard segments.count == 1,
              let kind = CookleTagRouteKind(rawValue: segments[0].lowercased()) else {
            return nil
        }
        guard let tagID = queryItems.first(where: { queryItem in
            queryItem.name == "id"
        })?.value else {
            return .tag(kind: kind)
        }
        guard !tagID.isEmpty else {
            return nil
        }
        return .tagDetail(
            kind: kind,
            id: tagID
        )
    }

    private static func parseSearchRoute(
        from pathComponents: [String],
        queryItems: [URLQueryItem]
    ) -> CookleRoute? {
        guard pathComponents.count == 1 else {
            return nil
        }
        let query = queryItems.first { queryItem in
            queryItem.name == "q"
        }?.value
        if let query,
           !query.isEmpty {
            return .search(query: query)
        }
        return .search(query: nil)
    }

    private static func parseDateRoute(from value: String) -> DateComponents? {
        let components = value.split(separator: "-")
        guard components.count == Self.dateComponentCount else {
            return nil
        }

        let yearText = String(components[Self.yearComponentIndex])
        let monthText = String(components[Self.monthComponentIndex])
        let dayText = String(components[Self.dayComponentIndex])
        guard yearText.count == Self.yearTextCount,
              monthText.count == Self.monthTextCount,
              dayText.count == Self.dayTextCount,
              let year = Int(yearText),
              let month = Int(monthText),
              let day = Int(dayText),
              Self.minimumDateComponentValue...Self.maximumYearComponentValue ~= year,
              Self.minimumDateComponentValue...Self.maximumMonthComponentValue ~= month,
              Self.minimumDateComponentValue...Self.maximumDayComponentValue ~= day else {
            return nil
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: .zero) ?? .current
        let dateComponents = DateComponents(
            calendar: calendar,
            year: year,
            month: month,
            day: day
        )
        guard let date = calendar.date(from: dateComponents) else {
            return nil
        }

        let resolved = calendar.dateComponents(
            [.year, .month, .day],
            from: date
        )
        guard resolved.year == year,
              resolved.month == month,
              resolved.day == day else {
            return nil
        }

        return .init(
            year: year,
            month: month,
            day: day
        )
    }
}
