import SwiftUI

enum SplitColumnVisibilityPolicy {
    static func revealSidebar(
        from visibility: NavigationSplitViewVisibility,
        isThreeColumn: Bool
    ) -> NavigationSplitViewVisibility {
        if visibility == .detailOnly || (isThreeColumn && visibility == .doubleColumn) {
            return .all
        }

        return visibility
    }

    static func revealContent(
        from visibility: NavigationSplitViewVisibility
    ) -> NavigationSplitViewVisibility {
        visibility == .detailOnly ? .doubleColumn : visibility
    }
}
