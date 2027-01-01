import SwiftUI

extension View {
    func cookleObserveInitialSidebarPresentation(
        columnVisibility: Binding<NavigationSplitViewVisibility>,
        hasCompletedInitialPresentation: Binding<Bool>
    ) -> some View {
        onGeometryChange(for: Bool.self) { geometry in
            let frame = geometry.frame(in: .global)
            return frame.minX >= 0 && frame.width > 0
        } action: { isOnscreen in
            if isOnscreen, columnVisibility.wrappedValue == .all {
                hasCompletedInitialPresentation.wrappedValue = true
            }
        }
    }

    /// A three-column split can briefly start detail-only, then settle on two
    /// columns with neither the source list nor a selection on narrow iPads.
    /// Request the leading list once during that initial presentation. Do not
    /// reassert visibility after the source has been displayed or selected.
    func cookleRecoverInitialSidebar(
        columnVisibility: Binding<NavigationSplitViewVisibility>,
        hasContentSelection: Bool,
        hasCompletedInitialPresentation: Binding<Bool>
    ) -> some View {
        onChange(of: columnVisibility.wrappedValue) { previous, current in
            guard !hasCompletedInitialPresentation.wrappedValue else {
                return
            }

            // A completed native presentation or a deliberate direct hide
            // consumes the startup opportunity without changing visibility.
            if current == .all || current == .doubleColumn {
                hasCompletedInitialPresentation.wrappedValue = true
            }

            // Observed on iPad mini portrait: all → detailOnly →
            // doubleColumn during the initial native layout.
            if previous == .detailOnly,
               current == .doubleColumn,
               !hasContentSelection {
                columnVisibility.wrappedValue = .all
            }
        }
        .onChange(of: hasContentSelection) {
            hasCompletedInitialPresentation.wrappedValue = true
        }
    }
}
