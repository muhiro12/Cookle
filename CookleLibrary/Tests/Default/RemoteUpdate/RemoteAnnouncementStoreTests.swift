import CookleLibrary
import Foundation
import MHPlatformCore
import Testing

@MainActor
struct RemoteAnnouncementStoreTests {
    private let fetchedAt = Date(timeIntervalSince1970: 1_000)

    @Test
    func displaysLocalizedNoticesWithinPublicationAndFreshnessWindows() throws {
        let store = RemoteUpdateOperations.makeAnnouncementStore()
        let feed = try decodeFeed()
        store.receive(.init(value: .value(feed), fetchedAt: fetchedAt))

        func titles(_ offset: TimeInterval, version: String = "4.4") -> [String] {
            store.visibleAnnouncements(
                installedVersion: MHAppVersion(version),
                at: fetchedAt.addingTimeInterval(offset),
                appLanguage: "ja",
                preferredLanguages: ["ja-JP"]
            )
            .map(\.title)
        }

        #expect(titles(-1).isEmpty)
        #expect(titles(0) == ["General"])
        #expect(titles(1) == ["月額プラン", "General"])
        #expect(titles(1, version: "4.3") == ["General"])
        #expect(titles(2) == ["General"])
        #expect(titles(86_400).isEmpty)
    }

    @Test
    func aWithdrawalOrInvalidSectionClearsAnEarlierNotice() throws {
        let feed = try decodeFeed()
        let empty = try JSONDecoder().decode(
            MHAnnouncementFeed.self,
            from: Data(#"{"schemaVersion":1,"defaultLanguage":"en","items":[]}"#.utf8)
        )
        let replacements: [MHRemoteConfigSection<MHAnnouncementFeed>] = [
            .missing, .invalid(CocoaError(.coderReadCorrupt)), .value(empty)
        ]
        for replacement in replacements {
            let store = RemoteUpdateOperations.makeAnnouncementStore()
            let original = MHRemoteConfigResponse(value: MHRemoteConfigSection.value(feed), fetchedAt: fetchedAt)
            store.receive(original)
            let newer = fetchedAt.addingTimeInterval(1)
            store.receive(.init(value: replacement, fetchedAt: newer))
            let visible = store.visibleAnnouncements(
                installedVersion: nil, at: newer, appLanguage: "en", preferredLanguages: ["en"]
            )
            #expect(visible.isEmpty)
        }
    }

    @Test
    func aNewFetchRestoresVisibilityAfterTheClockMovesBack() throws {
        let store = RemoteUpdateOperations.makeAnnouncementStore()
        let feed = try decodeFeed()
        let future = fetchedAt.addingTimeInterval(86_400)
        store.receive(.init(value: .value(feed), fetchedAt: future))
        store.receive(.init(value: .value(feed), fetchedAt: fetchedAt))
        let notices = store.visibleAnnouncements(
            installedVersion: nil, at: fetchedAt, appLanguage: "en", preferredLanguages: ["en"]
        )
        #expect(notices.map(\.id) == ["general"])
    }

    @Test(arguments: [("es", "Plan mensual en México"), ("ja", "月額プラン"), ("es-ES", "Plan mensual")])
    func appLanguagePreservesThePreferredRegionalTranslation(appLanguage: String, expected: String) throws {
        let store = RemoteUpdateOperations.makeAnnouncementStore()
        store.receive(.init(value: .value(try decodeFeed()), fetchedAt: fetchedAt))
        let notices = store.visibleAnnouncements(
            installedVersion: MHAppVersion("4.4"),
            at: fetchedAt.addingTimeInterval(1),
            appLanguage: appLanguage,
            preferredLanguages: ["en-GB", "es-MX"]
        )
        #expect(notices.first?.title == expected)
    }

    @Test
    func onlyDisplayedBodiesAreRememberedUntilWithdrawn() throws {
        let suite = "CookleAnnouncementsTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer {
            defaults.removePersistentDomain(forName: suite)
        }
        let preferences = MHPreferenceStore(userDefaults: defaults)
        let feed = try decodeFeed()
        let response = MHRemoteConfigResponse(value: MHRemoteConfigSection.value(feed), fetchedAt: fetchedAt)
        let notices = feed.visibleAnnouncements(
            installedVersion: MHAppVersion("4.4"), at: fetchedAt.addingTimeInterval(1), preferredLanguages: ["ja"]
        )
        let first = CookleAnnouncements(preferences: preferences)
        first.receive(response)
        #expect(first.unreadCount(in: notices) == 2)
        first.markAsRead("plan")
        #expect(first.unreadCount(in: notices) == 1)

        let reopened = CookleAnnouncements(preferences: preferences)
        // No successful fetch yet, then a malformed response.
        #expect(reopened.unreadCount(in: notices) == 1)
        reopened.receive(.init(value: .invalid(CocoaError(.coderReadCorrupt)), fetchedAt: fetchedAt))
        reopened.receive(response)
        let hiddenPlan = reopened.store.visibleAnnouncements(
            installedVersion: MHAppVersion("4.3"), at: fetchedAt, appLanguage: "fr"
        )
        #expect(hiddenPlan.map(\.id) == ["general"])
        #expect(reopened.unreadCount(in: hiddenPlan) == 1)
        #expect(reopened.unreadCount(in: notices) == 1)
        reopened.markAsRead("general")
        #expect(reopened.unreadCount(in: notices) == 0)

        let reduced = try JSONDecoder().decode(MHAnnouncementFeed.self, from: Data("""
        {"schemaVersion":1,"defaultLanguage":"en","items":[
          {"id":"general","localizations":{"en":{"title":"Updated","body":"Still published"}}}
        ]}
        """.utf8))
        reopened.receive(.init(value: .value(reduced), fetchedAt: fetchedAt))
        reopened.markAsRead("plan")
        #expect(preferences.codable(for: \.readAnnouncementIDs) == ["general"])
        reopened.receive(response)
        #expect(reopened.unreadCount(in: notices) == 1)
        reopened.receive(.init(value: .missing, fetchedAt: fetchedAt))
        #expect(preferences.codable(for: \.readAnnouncementIDs) == nil)
    }

    @Test
    func allUnreadAnnouncementsAreEligibleByDefaultAndRespectSavedChoices() throws {
        let suite = "CookleNotificationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer {
            defaults.removePersistentDomain(forName: suite)
        }
        let preferences = MHPreferenceStore(userDefaults: defaults)
        let feed = try decodeFeed()
        let response = MHRemoteConfigResponse(value: MHRemoteConfigSection.value(feed), fetchedAt: fetchedAt)
        let announcements = CookleAnnouncements(preferences: preferences)
        announcements.receive(response)
        let visible = announcements.store.visibleAnnouncements(
            installedVersion: MHAppVersion("4.4"), at: fetchedAt.addingTimeInterval(1), appLanguage: "ja"
        )
        let plan = try #require(visible.first { $0.id == "plan" })
        let general = try #require(visible.first { $0.id == "general" })
        #expect(announcements.notificationCandidates(in: visible) == visible)
        announcements.recordNotified([general.id])
        preferences.set(false, for: \.announcementNotifications)
        let optedOut = CookleAnnouncements(preferences: MHPreferenceStore(userDefaults: defaults))
        optedOut.receive(response)
        #expect(optedOut.notificationCandidates(in: visible).isEmpty)
        preferences.set(true, for: \.announcementNotifications)
        #expect(optedOut.notificationCandidates(in: visible) == [plan])
        #expect(optedOut.unreadCount(in: visible) == 2)
        optedOut.receive(.init(value: .missing, fetchedAt: fetchedAt))
        #expect(optedOut.notificationCandidates(in: visible).isEmpty)
        optedOut.receive(response)
        optedOut.markAsRead(plan.id)
        #expect(optedOut.notificationCandidates(in: visible).isEmpty)
    }

    @Test
    func reminderRequiresVisibilityAtDepartureAndDelivery() throws {
        let suite = "CookleReminderTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let announcements = CookleAnnouncements(preferences: .init(userDefaults: defaults))
        announcements.receive(.init(value: .value(try decodeFeed()), fetchedAt: fetchedAt))
        func eligible(after offset: TimeInterval) -> [String] {
            func visible(at date: Date) -> [MHAnnouncement] {
                announcements.store.visibleAnnouncements(
                    installedVersion: MHAppVersion("4.4"), at: date, appLanguage: "ja"
                )
            }
            let date = fetchedAt.addingTimeInterval(offset)
            guard let departure = announcements.reminderOnDeparture(at: date, visible: visible(at: date)) else {
                return []
            }
            let future = visible(at: departure.deliveryDate)
            return announcements.reminderCandidates(for: departure, visibleAtDelivery: future).map(\.id)
        }
        #expect(CookleAnnouncementReminder.delay == 82_800)
        #expect(eligible(after: -1).isEmpty)
        #expect(eligible(after: 1) == ["general"])
        #expect(eligible(after: 3_599) == ["general"])
        #expect(eligible(after: 3_600).isEmpty)
        let departure = CookleAnnouncementReminder(ids: ["general"], deliveryDate: fetchedAt.addingTimeInterval(82_800))
        let newer = fetchedAt.addingTimeInterval(5)
        announcements.receive(.init(value: .value(try decodeFeed()), fetchedAt: newer))
        func updatedCandidates() -> [String] {
            let visible = announcements.store.visibleAnnouncements(
                installedVersion: nil, at: departure.deliveryDate, appLanguage: "en"
            )
            return announcements.reminderCandidates(for: departure, visibleAtDelivery: visible).map(\.id)
        }
        #expect(updatedCandidates() == ["general"])
        announcements.receive(.init(value: .missing, fetchedAt: newer))
        #expect(updatedCandidates().isEmpty)
        announcements.receive(.init(value: .value(try decodeFeed()), fetchedAt: fetchedAt))
        announcements.markAsRead("general")
        #expect(eligible(after: 1).isEmpty)
    }

    @Test
    func revisitsPostponeOneReminderUntilItsOpportunityIsUsed() throws {
        let suite = "CookleReminderTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let prefs = MHPreferenceStore(userDefaults: defaults)
        let feed = try decodeFeed()
        let response = MHRemoteConfigResponse(value: MHRemoteConfigSection.value(feed), fetchedAt: fetchedAt)
        let announcements = CookleAnnouncements(preferences: prefs)
        announcements.receive(response)
        let visible = announcements.store.visibleAnnouncements(installedVersion: nil, at: fetchedAt, appLanguage: "en")
        for offset in 0..<10 {
            let departure = fetchedAt.addingTimeInterval(Double(offset))
            announcements.reconcileReminder(at: departure, isPending: true, isAuthorized: true)
            #expect(announcements.pendingReminder == nil)
            #expect(announcements.notificationCandidates(in: visible) == visible)
            let next = CookleAnnouncementReminder(ids: ["general"], deliveryDate: departure.addingTimeInterval(82_800))
            announcements.rememberScheduledReminder(next)
            #expect(announcements.pendingReminder == next)
        }
        let reopened = CookleAnnouncements(preferences: prefs)
        reopened.receive(response)
        let last = try #require(reopened.pendingReminder)
        #expect(last.deliveryDate == fetchedAt.addingTimeInterval(82_809))
        reopened.reconcileReminder(at: last.deliveryDate, isPending: false, isAuthorized: true)
        #expect(reopened.notificationCandidates(in: visible).isEmpty)
        #expect(reopened.unreadCount(in: visible) == 1)
    }

    @Test(arguments: [(false, true, -1), (true, true, 1), (false, false, 1)])
    func aCanceledOrBlockedReminderRemainsEligible(pending: Bool, authorized: Bool, offset: Int) throws {
        let suite = "CookleReminderTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let prefs = MHPreferenceStore(userDefaults: defaults)
        let announcements = CookleAnnouncements(preferences: prefs)
        announcements.rememberScheduledReminder(.init(ids: ["general", "plan"], deliveryDate: fetchedAt))
        let transition = fetchedAt.addingTimeInterval(Double(offset))
        announcements.reconcileReminder(at: transition, isPending: pending, isAuthorized: authorized)
        #expect(announcements.pendingReminder == nil)
        #expect(prefs.codable(for: \.notifiedAnnouncementIDs) == nil)
    }

    @Test
    func reminderRoutesDependOnTheNumberOfNotices() {
        let group = CookleAnnouncementReminder(ids: ["general", "plan"], deliveryDate: fetchedAt)
        let single = CookleAnnouncementReminder(ids: ["plan"], deliveryDate: fetchedAt)
        #expect(group.route == .settingsAnnouncements)
        #expect(single.route == .settingsAnnouncement("plan"))
    }

    private func decodeFeed() throws -> MHAnnouncementFeed {
        let json = """
        {"schemaVersion":1,"defaultLanguage":"en","items":[
          {"id":"plan","startsAt":1001,"endsAt":1002,"minimumVersion":"4.4",
           "localizations":{"en":{"title":"Monthly plan","body":"Plan update"},
                            "es":{"title":"Plan mensual","body":"Aviso"},
                            "es-MX":{"title":"Plan mensual en México","body":"Aviso"},
                            "ja":{"title":"月額プラン","body":"プランのお知らせ"}}},
          {"id":"general","localizations":{"en":{"title":"General","body":"General notice"}}}
        ]}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try decoder.decode(MHAnnouncementFeed.self, from: Data(json.utf8))
    }
}
