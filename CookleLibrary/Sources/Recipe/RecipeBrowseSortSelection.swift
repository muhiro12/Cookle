import Foundation

/// Persisted browse sort selection combining mode and direction into one value.
public enum RecipeBrowseSortSelection: String, CaseIterable, Identifiable, Sendable {
    case alphabeticalAscending
    case alphabeticalDescending
    case recentlyCreatedAscending
    case recentlyCreatedDescending
    case viewCountAscending
    case viewCountDescending
    case recentlyViewedAscending
    case recentlyViewedDescending
    case madeCountAscending
    case madeCountDescending

    public var id: Self {
        self
    }

    public var sortMode: RecipeBrowseSortMode {
        switch self {
        case .alphabeticalAscending,
             .alphabeticalDescending:
            .alphabetical
        case .recentlyCreatedAscending,
             .recentlyCreatedDescending:
            .recentlyCreated
        case .viewCountAscending,
             .viewCountDescending:
            .viewCount
        case .recentlyViewedAscending,
             .recentlyViewedDescending:
            .recentlyViewed
        case .madeCountAscending,
             .madeCountDescending:
            .madeCount
        }
    }

    public var isAscending: Bool {
        switch self {
        case .alphabeticalAscending,
             .recentlyCreatedAscending,
             .viewCountAscending,
             .recentlyViewedAscending,
             .madeCountAscending:
            true
        case .alphabeticalDescending,
             .recentlyCreatedDescending,
             .viewCountDescending,
             .recentlyViewedDescending,
             .madeCountDescending:
            false
        }
    }

    public init(
        sortMode: RecipeBrowseSortMode,
        isAscending: Bool
    ) {
        switch (sortMode, isAscending) {
        case (.alphabetical, true):
            self = .alphabeticalAscending
        case (.alphabetical, false):
            self = .alphabeticalDescending
        case (.recentlyCreated, true):
            self = .recentlyCreatedAscending
        case (.recentlyCreated, false):
            self = .recentlyCreatedDescending
        case (.viewCount, true):
            self = .viewCountAscending
        case (.viewCount, false):
            self = .viewCountDescending
        case (.recentlyViewed, true):
            self = .recentlyViewedAscending
        case (.recentlyViewed, false):
            self = .recentlyViewedDescending
        case (.madeCount, true):
            self = .madeCountAscending
        case (.madeCount, false):
            self = .madeCountDescending
        }
    }
}
