import MHPlatform
import UIKit
import UserNotifications

extension NotificationService {
    nonisolated static func isAnnouncement(_ response: UNNotificationResponse) -> Bool {
        response.notification.request.identifier.hasPrefix(CookleNotificationIdentifiers.announcementIdentifierPrefix)
    }

    func openAnnouncement(_ response: UNNotificationResponse) async {
        // Scene connection and notification-center callbacks can both describe the same tap.
        guard response.actionIdentifier == UNNotificationDefaultActionIdentifier,
              openedAnnouncementRequestIDs.insert(response.notification.request.identifier).inserted else {
            return
        }
        await handleNotificationResponse(response)
    }

    func scheduleAnnouncementDelivery() {
        let announcements = remoteConfiguration.announcements
        guard announcementDeliveryTask == nil,
              !announcements.notificationCandidates(in: remoteConfiguration.visibleAnnouncements()).isEmpty else {
            return
        }
        // Acquire execution time synchronously during UIKit's transition, before querying authorization.
        announcementBackgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Important announcements") {
            self.announcementDeliveryTask?.cancel()
            self.finishAnnouncementDelivery()
        }
        announcementDeliveryTask = Task {
            await deliverUnreadAnnouncements()
            if !Task.isCancelled {
                finishAnnouncementDelivery()
            }
        }
    }

    private func finishAnnouncementDelivery() {
        if announcementBackgroundTask != .invalid {
            UIApplication.shared.endBackgroundTask(announcementBackgroundTask)
            announcementBackgroundTask = .invalid
        }
        announcementDeliveryTask = nil
    }

    private func deliverUnreadAnnouncements() async {
        let settings = await notificationCenter.notificationSettings()
        guard isAuthorizationGranted(settings.authorizationStatus) else {
            return
        }
        let announcements = remoteConfiguration.announcements
        let ids = announcements.notificationCandidates(in: remoteConfiguration.visibleAnnouncements()).map(\.id)
        for id in ids {
            guard !Task.isCancelled, UIApplication.shared.applicationState == .background else {
                return
            }
            // The feed, opt-in, or read state can change while the preceding request is in flight.
            guard let notice = remoteConfiguration.visibleAnnouncements().first(where: { $0.id == id }),
                  announcements.reserveNotification(for: notice) else {
                continue
            }
            let content = UNMutableNotificationContent()
            content.title = notice.title
            content.body = notice.body
            content.interruptionLevel = .passive
            let url = CookleDeepLinkURLBuilder.preferredURL(for: .settingsAnnouncement(id))
            content.userInfo = NotificationConstants.payloadCodec.encode(.init(routes: .init(defaultRouteURL: url)))
            let identifier = CookleNotificationIdentifiers.announcementIdentifierPrefix + id
            do {
                try await notificationCenter.add(.init(identifier: identifier, content: content, trigger: nil))
            } catch {
                announcements.releaseNotificationReservation(for: id)
                syncLogger.warning("announcement notification request failed")
            }
        }
    }
}
