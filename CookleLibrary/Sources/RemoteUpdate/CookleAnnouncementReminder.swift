import Foundation

/// The IDs covered by a single, accepted local reminder and its intended delivery date.
public struct CookleAnnouncementReminder: Codable, Equatable, Sendable {
    /// Wait until the following day's usual usage window.
    public static let delay: TimeInterval = 82_800

    public let ids: [String]
    public let deliveryDate: Date

    public var route: CookleRoute {
        if ids.count == 1, let id = ids.first {
            return .settingsAnnouncement(id)
        }
        return .settingsAnnouncements
    }

    public init(ids: [String], deliveryDate: Date) {
        self.ids = ids
        self.deliveryDate = deliveryDate
    }
}
