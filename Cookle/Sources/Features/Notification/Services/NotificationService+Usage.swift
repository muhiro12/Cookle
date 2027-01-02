import Combine
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

extension NotificationService {
    var isApplicationInBackground: Bool {
        #if os(iOS)
        UIApplication.shared.applicationState == .background
        #elseif os(macOS)
        !NSApplication.shared.isActive
        #endif
    }

    func recordNotificationOpen(deliveredAt: Date, at date: Date = .now) {
        guard recordsUsage else {
            return
        }
        // UIKit can report activation before its notification response. Undo
        // only this activation's tentative independent sample in that order.
        if let activation = activationBeforeRecording, deliveredAt <= activation.date {
            suggestionState = activation.state
            activationBeforeRecording = nil
        }
        notificationOpenedThisForeground = true
        recordUsage(at: date, isNotificationResponse: true)
        scheduleLifecycleSynchronization()
    }

    func recordForegroundOpen(at date: Date = .now) {
        activationBeforeRecording = (date, suggestionState)
        recordUsage(at: date, isNotificationResponse: notificationOpenedThisForeground)
        scheduleLifecycleSynchronization()
    }

    func recordUsage(at date: Date, isNotificationResponse: Bool) {
        guard recordsUsage, CooklePreferences.suggestionNotificationMode != .off else {
            return
        }
        suggestionState = RecipeOperations.recordSuggestionUsage(
            in: suggestionState,
            at: date,
            isNotificationResponse: isNotificationResponse
        )
        saveSuggestionState()
        syncLogger.info(
            "suggestion usage recorded",
            metadata: ["source": isNotificationResponse ? "notification" : "independent"]
        )
    }

    func saveSuggestionState() {
        guard recordsUsage else {
            return
        }
        guard let value = suggestionState.encodedString() else {
            syncLogger.error("suggestion usage encoding failed")
            return
        }
        CooklePreferences.set(value, for: \.adaptiveRecipeSuggestionState)
    }

    func observeForegroundUsage() {
        remoteConfiguration.onAnnouncementsUpdated = { [weak self] in
            if let self, announcementDeparture != nil {
                updateAnnouncementReminder(at: .now)
            }
        }
        if !isApplicationInBackground {
            handleAnnouncementTransition()
        }
        observePlatformForegroundUsage()
    }

    private func observePlatformForegroundUsage() {
        #if os(iOS)
        observeMobileForegroundUsage()
        #else
        observeMacForegroundUsage()
        #endif
    }

    #if os(iOS)
    private func observeMobileForegroundUsage() {
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.handleAnnouncementTransition()
                }
            }
            .store(in: &usageObservers)
        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.recordForegroundOpen()
                }
            }
            .store(in: &usageObservers)
        NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.activationBeforeRecording = nil
                }
            }
            .store(in: &usageObservers)
        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.handleAnnouncementTransition(backgroundedAt: .now)
                    self?.notificationOpenedThisForeground = false
                    self?.activationBeforeRecording = nil
                }
            }
            .store(in: &usageObservers)
    }
    #elseif os(macOS)
    private func observeMacForegroundUsage() {
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.handleAnnouncementTransition()
                    self?.recordForegroundOpen()
                }
            }
            .store(in: &usageObservers)
        NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.handleAnnouncementTransition(backgroundedAt: .now)
                    self?.notificationOpenedThisForeground = false
                    self?.activationBeforeRecording = nil
                }
            }
            .store(in: &usageObservers)
    }
    #endif
}
