import SwiftUI

struct ContentView: View {
    @Environment(RemoteConfigurationService.self)
    private var remoteConfigurationService

    var body: some View {
        VStack(spacing: .zero) {
            RemoteAnnouncementBanner(store: remoteConfigurationService.announcements)
            MainView()
        }
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    ContentView()
}
