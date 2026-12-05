import SwiftUI

struct RemoteAnnouncementsView: View {
    private static let visibilityThreshold = 0.01

    @Environment(RemoteConfigurationService.self)
    private var remoteConfigurationService

    var selectedID: String?

    var body: some View {
        ActiveAnnouncements { announcements, _ in
            let displayed = selectedID.map { id in
                announcements.filter { $0.id == id }
            } ?? announcements
            if displayed.isEmpty, selectedID != nil {
                ContentUnavailableView("Announcement Unavailable", systemImage: "megaphone")
            } else if displayed.isEmpty {
                ContentUnavailableView("No Current Announcements", systemImage: "megaphone")
            } else {
                List(displayed) { announcement in
                    VStack(alignment: .leading) {
                        Text(verbatim: announcement.title)
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Text(verbatim: announcement.body)
                            .textSelection(.enabled)
                            .onScrollVisibilityChange(threshold: Self.visibilityThreshold) { isVisible in
                                if isVisible {
                                    remoteConfigurationService.announcements.markAsRead(announcement.id)
                                }
                            }
                    }
                }
            }
        }
        .navigationTitle("Announcements")
    }
}
