import SwiftUI

enum CompactSplitColumnPolicy {
    static func twoColumn(
        hasDetailSelection: Bool
    ) -> NavigationSplitViewColumn {
        if hasDetailSelection {
            return .detail
        }

        return .sidebar
    }

    static func threeColumn(
        hasContentSelection: Bool,
        hasDetailSelection: Bool
    ) -> NavigationSplitViewColumn {
        guard hasContentSelection else {
            return .sidebar
        }

        if hasDetailSelection {
            return .detail
        }

        return .content
    }
}
