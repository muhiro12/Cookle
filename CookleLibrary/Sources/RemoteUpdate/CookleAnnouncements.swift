import Foundation
import MHPlatformCore
import Observation

/// Tracks device-local read history for the current publication.
@preconcurrency
@MainActor
@Observable
public final class CookleAnnouncements {
    private struct PublishedItem: Decodable {
        let id: String
    }

    private struct Publication: Decodable {
        let items: [PublishedItem]
    }

    /// Evaluates localized notices using the original fetch time.
    public let store = RemoteUpdateOperations.makeAnnouncementStore()

    private let preferences: MHPreferenceStore?
    private var notifiedIDs: Set<String>
    private var readIDs: Set<String>
    @ObservationIgnored private var publishedIDs = Set<String>()

    /// Omit preferences for isolated environments.
    public init(preferences: MHPreferenceStore? = nil) {
        self.preferences = preferences
        notifiedIDs = preferences?.codable(for: \.notifiedAnnouncementIDs) ?? []
        readIDs = preferences?.codable(for: \.readAnnouncementIDs) ?? []
    }

    /// Reconciles against the complete publication, including temporarily hidden notices.
    public func receive(_ response: MHRemoteConfigResponse<MHRemoteConfigSection<MHAnnouncementFeed>>) {
        store.receive(response)
        switch response.value {
        case .value(let feed):
            // MHPlatform exposes all items through Codable and only filtered items through its query.
            guard let data = try? JSONEncoder().encode(feed),
                  let publication = try? JSONDecoder().decode(Publication.self, from: data) else {
                publishedIDs = []
                return
            }
            publishedIDs = Set(publication.items.map(\.id))
        case .missing:
            publishedIDs = []
        case .invalid:
            publishedIDs = []
            return
        }
        persist(readIDs.intersection(publishedIDs))
    }

    /// Counts unread notices in the current presentation.
    public func unreadCount(in announcements: [MHAnnouncement]) -> Int {
        announcements.count { !readIDs.contains($0.id) }
    }

    /// Ignores late visibility callbacks for withdrawn notices.
    public func markAsRead(_ id: String) {
        guard publishedIDs.contains(id), !readIDs.contains(id) else {
            return
        }
        persist(readIDs.union([id]))
    }

    /// Returns current notices eligible for a notification on this device.
    public func notificationCandidates(in visible: [MHAnnouncement]) -> [MHAnnouncement] {
        guard preferences?.bool(for: \.importantAnnouncementNotifications) == true else {
            return []
        }
        return visible.filter { notice in
            notice.id.hasPrefix("important-") && publishedIDs.contains(notice.id)
                && !readIDs.contains(notice.id) && !notifiedIDs.contains(notice.id)
        }
    }

    /// Reserves an eligible ID before the asynchronous system request to avoid duplicate delivery.
    public func reserveNotification(for announcement: MHAnnouncement) -> Bool {
        let id = announcement.id
        guard !notificationCandidates(in: [announcement]).isEmpty else {
            return false
        }
        notifiedIDs.insert(id)
        preferences?.setCodable(notifiedIDs, for: \.notifiedAnnouncementIDs)
        return true
    }

    /// A rejected system request can be retried on a later background transition.
    public func releaseNotificationReservation(for id: String) {
        notifiedIDs.remove(id)
        preferences?.setCodable(notifiedIDs.isEmpty ? nil : notifiedIDs, for: \.notifiedAnnouncementIDs)
    }

    private func persist(_ ids: Set<String>) {
        guard ids != readIDs else {
            return
        }
        readIDs = ids
        preferences?.setCodable(ids.isEmpty ? nil : ids, for: \.readAnnouncementIDs)
    }
}
