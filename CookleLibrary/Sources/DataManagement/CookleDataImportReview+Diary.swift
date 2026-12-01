import SwiftData

public extension CookleDataImportReview {
    /// Days whose content or recipe links differ under the given recipe choices.
    /// Unselected recipes use the automatic merge result for the initial summary.
    func diaryConflicts(for choices: [String: CookleDataRecipeImportChoice]) -> [DiaryConflict] {
        let targets = recipeTargets(for: choices)
        return matchingDays.filter { day in
            guard day.current.note == day.backup.note, day.current.meals.count == day.backup.meals.count else {
                return true
            }
            return zip(day.current.meals, day.backup.meals).contains { current, imported in
                guard current.type == imported.type, let currentID = current.recipeID,
                      let fileID = imported.fileRecipeID else {
                    return true
                }
                return targets[fileID] != currentID
            }
        }
    }
}

extension CookleDataImportReview {
    func recipeTargets(for choices: [String: CookleDataRecipeImportChoice]) -> [String: PersistentIdentifier] {
        var targets = unchangedRecipeTargets
        let automatic = CookleDataImportSelections.matchingRecipeChoices(for: self)
        let resolvedChoices = automatic.merging(choices) { _, choice in
            choice
        }
        for (fileID, choice) in resolvedChoices {
            switch choice {
            case .keepCurrent(let target), .useBackup(let target):
                targets[fileID] = target
            case .keepBoth:
                break
            }
        }
        return targets
    }
}
