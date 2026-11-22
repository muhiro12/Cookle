@testable import CookleLibrary
import Foundation
import Testing

struct CookingSessionSnapshotTests {
    @Test
    func init_clamps_step_index_to_bounds() {
        let snapshot = CookingSessionSnapshot(
            recipeID: "recipe-1",
            recipeName: "Pasta",
            steps: [
                "Boil water",
                "Cook pasta"
            ],
            currentStepIndex: 99,
            activeTimer: nil,
            updatedAt: Date(timeIntervalSinceReferenceDate: 100),
            isActive: true
        )

        #expect(snapshot.currentStepIndex == 1)
        #expect(snapshot.currentStep == "Cook pasta")
    }

    @Test
    func encode_and_decode_round_trip_preserves_snapshot() {
        let snapshot = CookingSessionSnapshot(
            recipeID: "recipe-1",
            recipeName: "Pasta",
            steps: [
                "Boil water",
                "Cook pasta"
            ],
            currentStepIndex: 1,
            activeTimer: .init(
                durationSeconds: 600,
                startedAt: Date(timeIntervalSinceReferenceDate: 200)
            ),
            updatedAt: Date(timeIntervalSinceReferenceDate: 300),
            isActive: true
        )

        let encodedValue = snapshot.encodedString()
        let decodedSnapshot = encodedValue.flatMap(
            CookingSessionSnapshot.decoded(from:)
        )

        #expect(decodedSnapshot == snapshot)
    }

    @Test
    func suggestedTimer_parses_minutes_from_supported_patterns() {
        let englishShort = CookingTimerSuggestionParser.suggestedTimer(
            for: "Bake for 10 min until golden."
        )
        let englishLong = CookingTimerSuggestionParser.suggestedTimer(
            for: "Rest for 10 minutes. 30 seconds before the end, add parsley."
        )
        let japanese = CookingTimerSuggestionParser.suggestedTimer(
            for: "１０分ほど煮込む。"
        )

        #expect(englishShort?.minutes == 10)
        #expect(englishLong?.minutes == 10)
        #expect(japanese?.minutes == 10)
    }

    @Test(arguments: [
        "Bake for 1.5 minutes.",
        "Bake for 1/2 minute.",
        "Rest for 5–10 minutes.",
        "Cocinar durante 1 hora y 30 minutos.",
        "Cocinar durante 5 a 10 minutos.",
        "Cocinar entre 5 y 10 minutos.",
        "Cocinar durante 1 minuto y medio.",
        "5分から10分煮る。",
        "30秒〜1分待つ。",
        "１．５分温める。",
        "Simmer for 1 hr. 30 min.",
        "Rest for 1 minute and 30 seconds.",
        "１分３０秒煮る。",
        "Simmer for 1 hour and 30 minutes.",
        "Add 3 mint leaves.",
        "１時間３０分煮る。",
        "１分半温める。"
    ])
    func uncertainStepDurationDoesNotSuggestAPartialTimer(step: String) {
        let snapshot = CookingSessionSnapshot(
            recipeID: "recipe",
            recipeName: "Soup",
            steps: [step],
            currentStepIndex: 0,
            activeTimer: nil,
            updatedAt: .now,
            isActive: true
        )

        #expect(snapshot.suggestedTimerMinutes == nil)
    }

    @Test
    func suggestedTimer_returns_nil_when_step_has_no_supported_pattern() {
        let suggestion = CookingTimerSuggestionParser.suggestedTimer(
            for: "Mix everything together and serve."
        )

        #expect(suggestion == nil)
    }

    @Test
    func unrepresentableMinuteCountKeepsTheCurrentTimer() {
        let startedAt = Date(timeIntervalSinceReferenceDate: 100)
        let snapshot = CookingSessionSnapshot(
            recipeID: "recipe",
            recipeName: "Soup",
            steps: ["Rest for \(Int.max) minutes."],
            currentStepIndex: 0,
            activeTimer: .init(durationSeconds: 60, startedAt: startedAt),
            updatedAt: startedAt,
            isActive: true
        )

        #expect(snapshot.suggestedTimerMinutes == nil)
        #expect(snapshot.startingTimer(durationMinutes: .max) == snapshot)

        let longTimer = CookingSessionTimerSnapshot(durationSeconds: .max, startedAt: startedAt)
        #expect(longTimer.remainingSeconds(at: startedAt) == .max)
    }

    @Test
    func timerStatus_reports_running_and_expired_states() {
        let startedAt = Date(timeIntervalSinceReferenceDate: 100)
        let snapshot = CookingSessionSnapshot(
            recipeID: "recipe-1",
            recipeName: "Pasta",
            steps: ["Boil water"],
            currentStepIndex: 0,
            activeTimer: .init(
                durationSeconds: 300,
                startedAt: startedAt
            ),
            updatedAt: startedAt,
            isActive: true
        )

        #expect(
            snapshot.timerStatus(
                at: Date(timeIntervalSinceReferenceDate: 220)
            ) == .running(remainingSeconds: 180)
        )
        #expect(
            snapshot.requiresTimerFollowUp(
                at: Date(timeIntervalSinceReferenceDate: 401)
            )
        )
        #expect(
            snapshot.timerStatus(
                at: Date(timeIntervalSinceReferenceDate: 401)
            ) == .expired
        )
    }
}
