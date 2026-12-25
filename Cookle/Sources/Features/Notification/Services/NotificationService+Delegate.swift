import MHPlatform
import UserNotifications

nonisolated private struct NotificationResponseDelivery: @unchecked Sendable {
    let response: UNNotificationResponse
    let completionHandler: () -> Void
}

extension NotificationService: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        guard Self.handlesNotificationRequest(notification.request) else {
            return []
        }
        let identifier = notification.request.identifier
        if identifier == CookleNotificationIdentifiers.announcementReminder {
            let deadline = notification.request.content.userInfo[ReminderPayload.deadline] as? Double
            await suppressForegroundReminder(deadline: deadline)
            return []
        }
        let prefix = CookleNotificationIdentifiers.announcementIdentifierPrefix
        if identifier.hasPrefix(prefix) {
            let id = String(identifier.dropFirst(prefix.count))
            await remoteConfiguration.announcements.releaseNotificationReservation(for: id)
            return []
        }
        let isSuggestion = CookleNotificationIdentifiers.isScheduledSuggestionIdentifier(identifier)
        if isSuggestion {
            let hasUsedMeal = await hasUsedCurrentMealToday()
            if hasUsedMeal {
                return []
            }
        }
        return [.sound, .list, .banner]
    }

    nonisolated func userNotificationCenter(_: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse,
                                            withCompletionHandler completionHandler: @escaping () -> Void) {
        let delivery = NotificationResponseDelivery(
            response: response,
            completionHandler: completionHandler
        )
        Task { @MainActor in
            defer {
                delivery.completionHandler()
            }
            guard Self.handlesNotificationRequest(delivery.response.notification.request) else {
                return
            }
            if Self.opensApp(delivery.response) {
                recordNotificationOpen(deliveredAt: delivery.response.notification.date)
            }
            if Self.isAnnouncement(delivery.response) {
                await openAnnouncement(delivery.response)
            } else {
                await handleNotificationResponse(delivery.response)
            }
        }
    }

    nonisolated func userNotificationCenter(_: UNUserNotificationCenter,
                                            openSettingsFor _: UNNotification?) {
        let settingsURL = CookleDeepLinkURLBuilder.preferredURL(for: .settingsNotifications)
        Task { @MainActor in
            routeLogger.info(
                "notification settings route requested",
                metadata: [
                    "route_url": settingsURL.absoluteString
                ]
            )
            await routeInbox.replacePendingURL(settingsURL)
        }
    }
}

extension NotificationService {
    nonisolated var deliversSuggestions: Bool {
        #if DEBUG
        !CookleCaptureEnvironment.isEnabled || CookleCaptureEnvironment.usesSuggestionDelivery
        #else
        true
        #endif
    }

    nonisolated private static func handlesNotificationRequest(_ request: UNNotificationRequest) -> Bool {
        #if DEBUG
        if CookleCaptureEnvironment.isEnabled {
            let identifier = request.identifier
            let contentKind = request.content.userInfo[NotificationConstants.contentKindUserInfoKey] as? String
            return CookleCaptureEnvironment.usesSuggestionDelivery
                && CookleNotificationIdentifiers.isManagedSuggestion(identifier: identifier, contentKind: contentKind)
        }
        #endif
        return true
    }

    nonisolated static func opensApp(_ response: UNNotificationResponse) -> Bool {
        guard handlesNotificationRequest(response.notification.request) else {
            return false
        }
        return response.actionIdentifier == UNNotificationDefaultActionIdentifier
            || response.actionIdentifier == CookleNotificationIdentifiers.browseRecipesActionIdentifier
    }

    func registerNotificationCategories() {
        MHNotificationOrchestrator.registerCategories(
            [NotificationConstants.suggestionCategoryDescriptor],
            center: notificationCenter
        )
    }

    private func hasUsedCurrentMealToday() -> Bool {
        guard CooklePreferences.suggestionNotificationMode == .adaptive else {
            return false
        }
        let now = Date.now
        let calendar = Calendar.current
        let meal = DiaryOperations.mealType(for: now, calendar: calendar)
        guard let usedAt = suggestionState.lastUsedAt[meal] else {
            return false
        }
        return calendar.isDate(usedAt, inSameDayAs: now)
    }
}
