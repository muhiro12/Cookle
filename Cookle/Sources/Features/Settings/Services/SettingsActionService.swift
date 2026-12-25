import Foundation
import Observation
@preconcurrency import SwiftData

@MainActor
@Observable
final class SettingsActionService {
    private let updates: RemoteUpdateOperations
    private let notificationService: NotificationService

    init(notificationService: NotificationService, updates: RemoteUpdateOperations) {
        self.updates = updates
        self.notificationService = notificationService
    }

    func prepareNotificationSettings() async {
        await notificationService.refreshAuthorizationStatus()
        await notificationService.refreshScheduledSuggestionDates()
    }

    func applyNotificationSettings() async {
        await notificationService.applySuggestionSettings()
    }

    func exportDocument(
        modelContainer: ModelContainer,
        format: CookleDataArchiveDocument.Format = .package
    ) async throws -> CookleDataArchiveDocument {
        do {
            let context = modelContainer.mainContext
            let duplicateDayReport = try DiaryOperations.duplicateDayReport(
                context: context
            )
            guard duplicateDayReport.hasConflicts == false else {
                throw SettingsActionError.duplicateDiaryDays
            }
            let exportedAt = Date.now
            let package = try await DataMaintenanceOperations.archivePackage(
                from: context,
                includingPhotoData: format == .package,
                exportedAt: exportedAt
            )
            return .init(archivePackage: package, format: format, exportedAt: exportedAt)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as SettingsActionError {
            throw error
        } catch {
            throw SettingsActionError.exportFailed
        }
    }

    nonisolated func validatedImportArchive(
        from url: URL
    ) async throws -> CookleDataArchive {
        let calendar = Calendar.current
        let validationTask = Task.detached(priority: .userInitiated) {
            try Task.checkCancellation()
            let archive = try CookleDataFileReader.validatedArchive(
                from: url,
                calendar: calendar
            )
            try Task.checkCancellation()
            return archive
        }
        return try await withTaskCancellationHandler {
            try await validationTask.value
        } onCancel: {
            validationTask.cancel()
        }
    }

    /// Builds the import review for a validated file without changing data.
    func importReview(
        for archive: CookleDataArchive,
        modelContainer: ModelContainer
    ) throws -> CookleDataImportReview {
        do {
            return try DataMaintenanceOperations.importReview(
                for: archive,
                context: modelContainer.mainContext
            )
        } catch CookleDataImportError.duplicateCurrentDiaryDays {
            throw SettingsActionError.duplicateDiaryDaysBeforeImport
        } catch {
            throw SettingsActionError.importFailed
        }
    }

    /// Merges a reviewed file using a choice for every conflict.
    ///
    /// A changed review is rethrown unchanged so the caller can ask again;
    /// every other failure leaves current data as it was.
    func importData(
        _ archive: CookleDataArchive,
        review: CookleDataImportReview,
        selections: CookleDataImportSelections,
        modelContainer: ModelContainer
    ) async throws -> CookleDataImportSummary {
        let summary = try await CookleMutationWorkflow.performMutation(
            updates: updates,
            context: modelContainer.mainContext
        ) {
            try CookleMutationWorkflow.requireCleanContext(modelContainer.mainContext)
            do {
                return try DataMaintenanceOperations.importArchive(
                    archive,
                    review: review,
                    selections: selections,
                    context: modelContainer.mainContext
                )
            } catch let error as CookleDataImportError {
                if case .duplicateCurrentDiaryDays = error {
                    throw SettingsActionError.duplicateDiaryDaysBeforeImport
                }
                throw error
            } catch {
                throw SettingsActionError.importFailed
            }
        }

        await reloadAfterImport()
        return summary
    }

    func replacementReview(
        for archive: CookleDataArchive,
        modelContainer: ModelContainer
    ) throws -> CookleDataReplacementReview? {
        guard archive.scope == .all else {
            return nil
        }
        do {
            return try DataMaintenanceOperations.replacementReview(
                for: archive,
                context: modelContainer.mainContext
            )
        } catch CookleDataImportError.incompleteCurrentLibrary {
            return nil
        }
    }

    /// Replaces all current data with a complete-library file.
    ///
    /// Every failure leaves current data as it was.
    func replaceAllData(
        with archive: CookleDataArchive,
        review: CookleDataReplacementReview,
        modelContainer: ModelContainer
    ) async throws -> CookleDataReplacementSummary {
        let summary = try await CookleMutationWorkflow.performMutation(
            updates: updates,
            context: modelContainer.mainContext
        ) {
            try CookleMutationWorkflow.requireCleanContext(modelContainer.mainContext)
            do {
                return try DataMaintenanceOperations.replaceAllData(
                    with: archive,
                    review: review,
                    context: modelContainer.mainContext
                )
            } catch CookleDataImportError.replacementReviewChanged {
                throw CookleDataImportError.replacementReviewChanged
            } catch {
                throw SettingsActionError.importFailed
            }
        }

        await reloadAfterImport()
        return summary
    }

    func deleteAllData(modelContainer: ModelContainer) async throws {
        let mutationOutcome = try await CookleMutationWorkflow.performMutation(
            updates: updates,
            context: modelContainer.mainContext
        ) {
            let context = modelContainer.mainContext
            try CookleMutationWorkflow.requireCleanContext(context)
            do {
                let mutationOutcome = try DataMaintenanceOperations.deleteAllWithOutcome(
                    context: context
                )
                try context.save()
                return mutationOutcome
            } catch {
                context.rollback()
                throw error
            }
        }

        if mutationOutcome.effects.contains(.diaryDataChanged) {
            CookleWidgetReloader.reloadTodayDiaryWidget()
        }

        if mutationOutcome.effects.contains(.recipeDataChanged) {
            CookleWidgetReloader.reloadRecipeWidgets()
        }

        if mutationOutcome.effects.contains(.notificationPlanChanged) {
            await notificationService.synchronizeScheduledSuggestions()
        }
    }
}

private extension SettingsActionService {
    enum SettingsActionError: LocalizedError {
        case duplicateDiaryDays
        case duplicateDiaryDaysBeforeImport
        case exportFailed
        case importFailed

        var errorDescription: String? {
            switch self {
            case .duplicateDiaryDays:
                String(
                    localized: """
                    Open Diaries and merge duplicate diary entries before exporting your data. \
                    No file was created, and your data was not changed.
                    """
                )
            case .exportFailed:
                String(
                    localized: "Cookle couldn’t export your data. Your data was not changed."
                )
            case .duplicateDiaryDaysBeforeImport:
                String(
                    localized: """
                    Some days in this file already have more than one diary on this device. Open Diaries \
                    and merge duplicate diary entries, then import again. Your data was not changed.
                    """
                )
            case .importFailed:
                String(
                    localized: "Cookle couldn’t import the file. Your current data was not changed."
                )
            }
        }
    }

    func reloadAfterImport() async {
        CookleWidgetReloader.reloadTodayDiaryWidget()
        CookleWidgetReloader.reloadRecipeWidgets()
        await notificationService.synchronizeScheduledSuggestions()
    }
}
