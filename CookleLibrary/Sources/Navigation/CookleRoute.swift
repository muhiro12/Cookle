/// Canonical in-app destinations that can be represented by external URLs.
public enum CookleRoute: Equatable, Sendable {
    case home
    case diary
    case diaryDate(year: Int, month: Int, day: Int)
    case recipe
    case recipeDetail(String)
    case photo
    case photoDetail(String)
    case tag(kind: CookleTagRouteKind)
    case tagDetail(kind: CookleTagRouteKind, id: String)
    case search(query: String?)
    case settings
    /// Opens notification permission and delivery preferences.
    case settingsNotifications
    case settingsSubscription
    case settingsLicense
    /// Opens the list of current announcements.
    case settingsAnnouncements
    /// Opens the published announcement identified by its stable ID.
    case settingsAnnouncement(String)
}
