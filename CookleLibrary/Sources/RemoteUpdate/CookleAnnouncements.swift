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

    /// The last accepted request kept across app launches.
    public var pendingReminder: CookleAnnouncementReminder? {
        preferences?.codable(for: \.pendingAnnouncementReminder)
    }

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
        guard preferences?.bool(for: \.announcementNotifications) == true else {
            return []
        }
        return visible.filter { notice in
            publishedIDs.contains(notice.id) && !readIDs.contains(notice.id) && !notifiedIDs.contains(notice.id)
        }
    }

    /// Only notices behind the badge when the user leaves can trigger this reminder.
    public func reminderOnDeparture(at date: Date, visible: [MHAnnouncement]) -> CookleAnnouncementReminder? {
        let ids = notificationCandidates(in: visible).map(\.id)
        guard !ids.isEmpty else {
            return nil
        }
        return .init(ids: ids, deliveryDate: date.addingTimeInterval(CookleAnnouncementReminder.delay))
    }

    /// Recheck the latest publication at the scheduled time, including its original fetch age.
    public func reminderCandidates(
        for departure: CookleAnnouncementReminder,
        visibleAtDelivery: [MHAnnouncement]
    ) -> [MHAnnouncement] {
        let originalIDs = Set(departure.ids)
        return notificationCandidates(in: visibleAtDelivery).filter { originalIDs.contains($0.id) }
    }

    /// Scheduling does not mark the notices read or notified.
    public func rememberScheduledReminder(_ reminder: CookleAnnouncementReminder) {
        preferences?.setCodable(reminder, for: \.pendingAnnouncementReminder)
    }

    /// A cleared notification is no longer in Notification Center. Once its deadline passed
    /// and the OS no longer has it pending, consume that opportunity to avoid repeated nudges.
    public func reconcileReminder(at transition: Date, isPending: Bool, isAuthorized: Bool) {
        guard let reminder = pendingReminder else {
            return
        }
        if !isPending, isAuthorized, transition >= reminder.deliveryDate {
            recordNotified(reminder.ids)
        }
        preferences?.setCodable(nil, for: \.pendingAnnouncementReminder)
    }

    /// The system's delivered notification or its tap provides direct evidence.
    public func recordNotified(_ ids: [String]) {
        let updated = notifiedIDs.union(ids)
        if updated != notifiedIDs {
            notifiedIDs = updated
            preferences?.setCodable(updated, for: \.notifiedAnnouncementIDs)
        }
    }

    /// A legacy immediate request suppressed in the foreground may be retried.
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
