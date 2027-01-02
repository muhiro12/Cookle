import MHPlatform
#if os(iOS)
import UIKit
#endif
import UserNotifications

extension NotificationService {
    nonisolated enum ReminderPayload {
        static let ids = "announcementIDs"
        static let deadline = "announcementDeadline"
    }

    nonisolated static func isAnnouncement(_ response: UNNotificationResponse) -> Bool {
        let identifier = response.notification.request.identifier
        return identifier == CookleNotificationIdentifiers.announcementReminder
            || identifier.hasPrefix(CookleNotificationIdentifiers.announcementIdentifierPrefix)
    }

    func openAnnouncement(_ response: UNNotificationResponse) async {
        let notification = response.notification
        let occurrence = "\(notification.request.identifier):\(notification.date.timeIntervalSinceReferenceDate)"
        guard response.actionIdentifier == UNNotificationDefaultActionIdentifier,
              openedAnnouncementRequestIDs.insert(occurrence).inserted else {
            return
        }
        if let ids = notification.request.content.userInfo[ReminderPayload.ids] as? [String] {
            remoteConfiguration.announcements.recordNotified(ids)
        }
        await handleNotificationResponse(response)
    }

    func suppressForegroundReminder(deadline: Double?) {
        let announcements = remoteConfiguration.announcements
        if let pending = announcements.pendingReminder,
           deadline == pending.deliveryDate.timeIntervalSinceReferenceDate {
            announcements.reconcileReminder(at: .now, isPending: true, isAuthorized: false)
        }
    }

    func handleAnnouncementTransition(backgroundedAt departure: Date? = nil) {
        announcementDeparture = departure.flatMap { date in
            remoteConfiguration.announcements.reminderOnDeparture(
                at: date,
                visible: remoteConfiguration.visibleAnnouncements(at: date)
            )
        }
        updateAnnouncementReminder(at: departure ?? .now)
    }

    func updateAnnouncementReminder(at transition: Date) {
        let departure = announcementDeparture
        let previous = announcementDeliveryTask
        announcementRevision += 1
        let revision = announcementRevision
        #if os(iOS)
        if isApplicationInBackground, announcementBackgroundTask == .invalid {
            announcementBackgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Announcements") {
                self.announcementDeliveryTask?.cancel()
                self.endAnnouncementBackgroundTask()
            }
        }
        #endif
        // Serialize system requests across quick exits and returns, including an add already in flight.
        announcementDeliveryTask = Task {
            await previous?.value
            defer {
                if revision == announcementRevision {
                    announcementDeliveryTask = nil
                    endAnnouncementBackgroundTask()
                }
            }
            await replaceAnnouncementReminder(departure: departure, transition: transition, revision: revision)
        }
    }

    private func endAnnouncementBackgroundTask() {
        #if os(iOS)
        if announcementBackgroundTask != .invalid {
            UIApplication.shared.endBackgroundTask(announcementBackgroundTask)
            announcementBackgroundTask = .invalid
        }
        #endif
    }

    private func replaceAnnouncementReminder(
        departure: CookleAnnouncementReminder?,
        transition: Date,
        revision: Int
    ) async {
        let announcements = remoteConfiguration.announcements
        let identifier = CookleNotificationIdentifiers.announcementReminder
        let settings = await notificationCenter.notificationSettings()
        let authorized = isAuthorizationGranted(settings.authorizationStatus)
        let pending = await notificationCenter.pendingNotificationRequests()
        let isPending = pending.contains { $0.identifier == identifier }
        let delivered = await notificationCenter.deliveredNotifications()
        for notification in delivered where notification.request.identifier == identifier {
            if let ids = notification.request.content.userInfo[ReminderPayload.ids] as? [String] {
                announcements.recordNotified(ids)
            }
        }
        announcements.reconcileReminder(at: transition, isPending: isPending, isAuthorized: authorized)
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard let departure, authorized, revision == announcementRevision, !Task.isCancelled,
              isApplicationInBackground else {
            return
        }
        let notices = announcements.reminderCandidates(
            for: departure,
            visibleAtDelivery: remoteConfiguration.visibleAnnouncements(at: departure.deliveryDate)
        )
        let reminder = CookleAnnouncementReminder(
            ids: notices.map(\.id),
            deliveryDate: departure.deliveryDate
        )
        let interval = reminder.deliveryDate.timeIntervalSinceNow
        guard let first = notices.first, interval > 0 else {
            return
        }
        let content = reminderContent(reminder, first: first)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        do {
            try await notificationCenter.add(.init(identifier: identifier, content: content, trigger: trigger))
            announcements.rememberScheduledReminder(reminder)
        } catch {
            syncLogger.warning("announcement reminder could not be scheduled")
        }
    }

    private func reminderContent(
        _ reminder: CookleAnnouncementReminder,
        first: MHAnnouncement
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        let single = reminder.ids.count == 1
        content.title = single ? first.title : String(localized: "Announcements")
        content.body = single ? first.body : String(localized: "You have unread announcements in Cookle.")
        content.interruptionLevel = .passive
        let url = CookleDeepLinkURLBuilder.preferredURL(for: reminder.route)
        content.userInfo = NotificationConstants.payloadCodec.encode(.init(routes: .init(defaultRouteURL: url)))
        content.userInfo[ReminderPayload.ids] = reminder.ids
        content.userInfo[ReminderPayload.deadline] = reminder.deliveryDate.timeIntervalSinceReferenceDate
        return content
    }
}
