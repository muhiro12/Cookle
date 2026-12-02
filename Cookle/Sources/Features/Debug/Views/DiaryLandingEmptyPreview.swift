#if DEBUG
import SwiftUI

struct DiaryLandingEmptyPreview: View {
    private static let assembly = CookleSampleDataContext.makeSharedContext(profile: .empty)

    var body: some View {
        NavigationStack {
            DiaryListView()
        }
        .cooklePreviewAppAssembly(Self.assembly)
    }
}

#Preview("Empty diary landing") {
    DiaryLandingEmptyPreview()
}
#endif
