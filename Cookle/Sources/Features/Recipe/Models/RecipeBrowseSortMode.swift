import SwiftUI

extension RecipeBrowseSortMode {
    var title: LocalizedStringKey {
        switch self {
        case .recentlyViewed:
            "Last Viewed"
        case .alphabetical:
            "Alphabetical"
        case .recentlyCreated:
            "Recently Created"
        case .madeCount:
            "Made Count"
        case .viewCount:
            "View Count"
        }
    }
}
