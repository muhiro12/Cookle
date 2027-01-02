import CookleLibrary
import Foundation
import SwiftData
import WidgetKit

struct DiaryProvider: AppIntentTimelineProvider {
    private enum RefreshInterval {
        static let timelineRefreshHours = 6
        static let fallbackRefreshSeconds = 3_600
    }

    func placeholder(in _: Context) -> DiaryEntry {
        .init(
            date: .now,
            titleText: String(localized: "Today"),
            breakfastText: "—",
            lunchText: "—",
            dinnerText: "—",
            noteText: "",
            deepLinkURL: CookleDeepLinkURLBuilder.preferredDiaryURL()
        )
    }

    func snapshot(for configuration: DiaryConfigurationAppIntent, in _: Context) -> DiaryEntry {
        do {
            let modelContext = try ModelContainerFactory.sharedContext()
            return try makeEntry(
                date: .now,
                context: modelContext,
                selection: configuration.selection
            )
        } catch {
            return makeErrorEntry(date: .now)
        }
    }

    func timeline(for configuration: DiaryConfigurationAppIntent, in _: Context) -> Timeline<DiaryEntry> {
        let now = Date.now
        let entry: DiaryEntry = {
            do {
                let modelContext = try ModelContainerFactory.sharedContext()
                return try makeEntry(
                    date: now,
                    context: modelContext,
                    selection: configuration.selection
                )
            } catch {
                return makeErrorEntry(date: now)
            }
        }()

        let nextRefreshDate = timelineRefreshDate(date: now, selection: configuration.selection)
        return .init(entries: [entry], policy: .after(nextRefreshDate))
    }
}

private extension DiaryProvider {
    func makeEntry(date: Date, context: ModelContext, selection: DiaryWidgetSelection) throws -> DiaryEntry {
        guard let diary = try diary(for: selection, date: date, context: context) else {
            return makeEmptyEntry(date: date, selection: selection)
        }
        return .init(
            date: date,
            titleText: diary.date.formatted(.dateTime.year().month().day().weekday()),
            breakfastText: mealText(for: .breakfast, from: diary),
            lunchText: mealText(for: .lunch, from: diary),
            dinnerText: mealText(for: .dinner, from: diary),
            noteText: diary.note,
            deepLinkURL: CookleDeepLinkURLBuilder.preferredDiaryURL(
                for: diary.date
            )
        )
    }

    func diary(for selection: DiaryWidgetSelection, date: Date, context: ModelContext) throws -> Diary? {
        switch selection {
        case .latest:
            return try DiaryOperations.latestDiary(context: context)
        case .today:
            return try DiaryOperations.diary(on: date, context: context)
        case .random:
            return try DiaryOperations.randomDiary(context: context)
        }
    }

    func timelineRefreshDate(date: Date, selection: DiaryWidgetSelection) -> Date {
        switch selection {
        case .today:
            return CookleWidgetTimelineRefreshPolicy.startOfNextDay(
                after: date
            ) ?? date.addingTimeInterval(
                TimeInterval(RefreshInterval.fallbackRefreshSeconds)
            )
        case .latest,
             .random:
            if let nextDate = Calendar.current.date(
                byAdding: .hour,
                value: RefreshInterval.timelineRefreshHours,
                to: date
            ) {
                return nextDate
            }
            return date.addingTimeInterval(
                TimeInterval(RefreshInterval.fallbackRefreshSeconds)
            )
        }
    }

    func mealText(for type: DiaryObjectType, from diary: Diary) -> String {
        let meals = (diary.objects ?? [])
            .filter { diaryObject in
                diaryObject.type == type
            }
            .sorted()
            .compactMap { diaryObject in
                diaryObject.recipe?.name
            }
        return meals.first ?? "—"
    }

    func makeEmptyEntry(date: Date, selection: DiaryWidgetSelection) -> DiaryEntry {
        let titleText: String
        switch selection {
        case .today:
            titleText = date.formatted(.dateTime.year().month().day().weekday())
        case .latest,
             .random:
            titleText = String(localized: "No Diaries")
        }

        return .init(
            date: date,
            titleText: titleText,
            breakfastText: "—",
            lunchText: "—",
            dinnerText: "—",
            noteText: "",
            deepLinkURL: CookleDeepLinkURLBuilder.preferredDiaryURL()
        )
    }

    func makeErrorEntry(date: Date) -> DiaryEntry {
        .init(
            date: date,
            titleText: String(localized: "Error"),
            breakfastText: "—",
            lunchText: "—",
            dinnerText: "—",
            noteText: "",
            deepLinkURL: CookleDeepLinkURLBuilder.preferredDiaryURL()
        )
    }
}
