import Foundation

/// Supported sort modes for recipe browse and search surfaces.
public enum RecipeBrowseSortMode: String, CaseIterable, Identifiable, Sendable {
    case recentlyViewed
    case alphabetical
    case recentlyCreated
    case madeCount
    case viewCount

    public var id: Self {
        self
    }
}
