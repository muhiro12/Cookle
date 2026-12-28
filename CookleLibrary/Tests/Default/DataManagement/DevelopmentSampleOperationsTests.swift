#if DEBUG
@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct DevelopmentSampleOperationsTests: MutationRollbackTestSupport {
    private enum FixtureError: Error {
        case interrupted
    }

    @Test(arguments: [true, false])
    func developmentStoreOnlySeedsOnFirstCreation(automaticallyInsertsSamples: Bool) throws {
        try withDiskStore { url in
            var photoLoads = 0
            let initial = try DevelopmentSampleOperations.openDevelopmentStore(
                at: url, automaticallyInsertsSamples: automaticallyInsertsSamples
            ) {
                photoLoads += 1
                return [:]
            }
            let initialCounts = try DiagnosticRecordCounts.read(container: initial)
            #expect(photoLoads == (automaticallyInsertsSamples ? 1 : 0))
            #expect(initialCounts.recipes == (automaticallyInsertsSamples ? 5 : 0))
            #expect(initialCounts.diaries == (automaticallyInsertsSamples ? 10 : 0))

            let reopened = try DevelopmentSampleOperations.openDevelopmentStore(
                at: url, automaticallyInsertsSamples: true
            ) {
                Issue.record("Reopening an existing store must skip fixture preparation.")
                return [:]
            }
            #expect(try DiagnosticRecordCounts.read(container: reopened) == initialCounts)
        }
    }

    @Test
    func sampleInsertionCommitsOnceAndRejectsDuplicatesAfterReopen() throws {
        try withDiskStore { url in
            let context = try makeContext(at: url)
            let baseDate = Date(timeIntervalSince1970: 1_789_344_000)
            let expected = try CookleSampleStore.make(baseDate: baseDate)
            try DevelopmentSampleOperations.insert(context: context, storeURL: url, baseDate: baseDate, photoData: [:])
            let reopened = try makeContext(at: url)
            #expect(try reopened.fetch(.recipes(.all)).map(\.name) == expected.recipes.map(\.name).sorted())
            #expect(try DiagnosticRecordCounts.read(container: reopened.container).diaries == expected.diaries.count)
            #expect(throws: DevelopmentSampleOperations.SampleError.nonemptyStore) {
                try DevelopmentSampleOperations.insert(
                    context: reopened, storeURL: url, baseDate: baseDate, photoData: [:]
                )
            }
        }
    }

    @Test
    func refusesOtherStoreAndPreservesPendingEdits() throws {
        try withDiskStore { url in
            let context = try makeContext(at: url)
            #expect(throws: DevelopmentSampleOperations.SampleError.unsafeStore) {
                try DevelopmentSampleOperations.insert(
                    context: context, storeURL: url.appendingPathExtension("other")
                ) { _ in
                    Issue.record("The wrong store must never invoke the fixture builder.")
                }
            }
            let recipe = makeRecipe(context: context, name: "Unsaved")
            #expect(throws: DevelopmentSampleOperations.SampleError.pendingChanges) {
                try DevelopmentSampleOperations.insert(context: context, storeURL: url) { _ in
                    Issue.record("Pending edits must never reach the fixture builder.")
                }
            }
            #expect(recipe.name == "Unsaved")
            #expect(context.hasChanges)
            #expect(try DiagnosticRecordCounts.read(container: context.container).isEmpty)
            #expect(context.hasChanges)
        }
    }

    @Test
    func fixtureFailureRollsBackAndAllowsManualRetry() throws {
        try withDiskStore { url in
            let context = try makeContext(at: url)
            #expect(throws: FixtureError.interrupted) {
                try DevelopmentSampleOperations.insert(context: context, storeURL: url) { context in
                    _ = makeRecipe(context: context, name: "Discard")
                    throw FixtureError.interrupted
                }
            }
            #expect(!context.hasChanges)
            #expect(try DiagnosticRecordCounts.read(container: context.container).isEmpty)
            #expect(!context.autosaveEnabled)
            try DevelopmentSampleOperations.insert(context: context, storeURL: url) { context in
                _ = makeRecipe(context: context, name: "Retry")
            }
            let reopened = try makeContext(at: url)
            #expect(try reopened.fetch(.recipes(.all)).map(\.name) == ["Retry"])
        }
    }

    @Test
    func detachedStructuralRecordsPreventSampleInsertion() throws {
        try withDiskStore { url in
            let context = try makeContext(at: url)
            _ = try IngredientObject.create(context: context, ingredient: "Salt", amount: "1 tsp", order: 1)
            try context.save()
            let counts = try DiagnosticRecordCounts.read(container: context.container)
            #expect(counts.recipes == 0)
            #expect(counts.ingredientObjects == 1)
            #expect(!counts.isEmpty)
            #expect(throws: DevelopmentSampleOperations.SampleError.nonemptyStore) {
                try DevelopmentSampleOperations.insert(context: context, storeURL: url) { _ in
                    Issue.record("Detached rows must be preserved.")
                }
            }
        }
    }

    @Test
    func publicInsertionRejectsAnEmptyStoreAtAnotherLocation() throws {
        try withDiskStore { url in
            let context = try makeContext(at: url)
            #expect(!DevelopmentSampleOperations.allowsMutations(container: context.container))
            #expect(throws: DevelopmentSampleOperations.SampleError.unsafeStore) {
                try DevelopmentSampleOperations.insert(context: context, baseDate: .now, photoData: [:])
            }
            #expect(try DiagnosticRecordCounts.read(container: context.container).isEmpty)
        }
    }

    @Test
    func openingRejectsRedirectedDevelopmentDirectory() throws {
        try withDiskStore { target in
            let redirect = target.appendingPathExtension("link")
            let targetStore = target.appending(path: "default.store")
            try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
            try FileManager.default.createSymbolicLink(at: redirect, withDestinationURL: target)

            #expect(throws: DevelopmentSampleOperations.SampleError.unsafeStore) {
                try DevelopmentSampleOperations.openDevelopmentStore(
                    at: redirect.appending(path: "default.store"),
                    automaticallyInsertsSamples: false
                ) {
                    [:]
                }
            }
            #expect(!FileManager.default.fileExists(atPath: targetStore.path))
        }
    }

    @Test
    func openingRejectsDanglingStoreFileLink() throws {
        try withDiskStore { url in
            let target = url.appendingPathExtension("target")
            try FileManager.default.createSymbolicLink(at: url, withDestinationURL: target)

            #expect(throws: DevelopmentSampleOperations.SampleError.unsafeStore) {
                try DevelopmentSampleOperations.openDevelopmentStore(
                    at: url, automaticallyInsertsSamples: false
                ) {
                    [:]
                }
            }
            #expect(!FileManager.default.fileExists(atPath: target.path))
        }
    }

    @Test
    func refusesCloudReadOnlyMemoryAndUnexpectedConfigurations() {
        let url = URL.temporaryDirectory.appending(path: "CookleDevelopmentPolicy.store")
        let configurations: [ModelConfiguration] = [
            .init(url: url, cloudKitDatabase: .private("iCloud.example.development")),
            .init(url: url, allowsSave: false, cloudKitDatabase: .none),
            .init(isStoredInMemoryOnly: true, groupContainer: .none, cloudKitDatabase: .none),
            .init(url: Database.url, cloudKitDatabase: .none),
            .init(url: Database.legacyURL, cloudKitDatabase: .none)
        ]
        for configuration in configurations {
            #expect(!DevelopmentSampleOperations.allowsMutations(configurations: [configuration], storeURL: url))
        }
        #expect(!DevelopmentSampleOperations.allowsMutations(configurations: [], storeURL: url))
        #expect(!DevelopmentSampleOperations.allowsMutations(
            configurations: [.init(url: url, cloudKitDatabase: .none), .init(url: url, cloudKitDatabase: .none)],
            storeURL: url
        ))
        #expect(DevelopmentSampleOperations.allowsMutations(
            configurations: [.init(url: Database.url, cloudKitDatabase: .none)], storeURL: Database.url
        ))
    }
}
#endif
