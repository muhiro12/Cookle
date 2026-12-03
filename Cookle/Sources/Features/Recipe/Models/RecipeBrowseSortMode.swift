import SwiftUI

extension RecipeBrowseSortMode {
    var title: LocalizedStringKey {
        switch self {
        case .alphabetical:
            "Alphabetical"
        case .recentlyCreated:
            "Recently Created"
        case .viewCount:
            "View Count"
        case .recentlyViewed:
            "Last Viewed"
        case .madeCount:
            "Made Count"
        }
    }
}
