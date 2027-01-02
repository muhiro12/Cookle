#if os(macOS)
import SwiftData

@MainActor
final class WatchRecipeSyncService {
    init(modelContext _: ModelContext? = nil) {
        // WatchConnectivity is supported by the iOS host, not macOS.
    }
}
#endif
