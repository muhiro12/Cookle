#if DEBUG
import SwiftUI

private struct WatchCookingPreviews: View {
    static let activeSnapshot = CookleSampleProfile.longText.cookingSnapshot(
        locale: .init(identifier: "ja")
    )

    @StateObject private var cookingSessionStore: WatchCookingSessionStore

    private let showsTimerOnly: Bool

    var body: some View {
        Group {
            if showsTimerOnly,
               let snapshot = cookingSessionStore.activeSnapshot {
                ScrollView {
                    WatchCookingTimerSection(snapshot: snapshot)
                        .padding()
                }
            } else {
                ContentView()
            }
        }
        .environmentObject(cookingSessionStore)
        .environment(\.locale, Locale(identifier: "ja_JP"))
    }

    init(
        snapshot: CookingSessionSnapshot?,
        showsTimerOnly: Bool = false
    ) {
        _cookingSessionStore = StateObject(
            wrappedValue: WatchCookingSessionStore(previewSnapshot: snapshot)
        )
        self.showsTimerOnly = showsTimerOnly
    }
}

#Preview("Empty") {
    WatchCookingPreviews(snapshot: nil)
}

#Preview("Long Japanese Steps") {
    WatchCookingPreviews(snapshot: WatchCookingPreviews.activeSnapshot)
}

#Preview("Timer Idle") {
    WatchCookingPreviews(
        snapshot: WatchCookingPreviews.activeSnapshot,
        showsTimerOnly: true
    )
}

#Preview("Timer Running") {
    WatchCookingPreviews(
        snapshot: WatchCookingPreviews.activeSnapshot?.startingTimer(
            durationMinutes: 8
        ),
        showsTimerOnly: true
    )
}

#Preview("Timer Expired") {
    WatchCookingPreviews(
        snapshot: WatchCookingPreviews.activeSnapshot?.startingTimer(
            durationMinutes: 1,
            startedAt: .now.addingTimeInterval(-120)
        ),
        showsTimerOnly: true
    )
}
#endif
