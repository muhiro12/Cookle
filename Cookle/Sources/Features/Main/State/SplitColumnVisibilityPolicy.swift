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

    /// The native layout may hide the leading source at initial presentation or
    /// by user choice. Put the selectable source in the first visible column
    /// without changing native visibility. Compact navigation owns its own
    /// preferred column and ignores this policy.
    static func fallbackSourceColumn(
        from visibility: NavigationSplitViewVisibility,
        hasContentSelection: Bool,
        isExpanded: Bool
    ) -> NavigationSplitViewColumn? {
        guard isExpanded, !hasContentSelection else {
            return nil
        }

        if visibility == .detailOnly {
            return .detail
        }

        if visibility == .doubleColumn {
            return .content
        }

        return nil
    }
}
