#if os(iOS)
@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct ShareRecipeStoreAccessTests {
    @Test
    func refusesMissingStoreAndUnpreparedBuild() throws {
        let fixture = makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let access = fixture.access
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) {
            _ = try access.extensionAuthorization(installation: "build1")
        }
        #expect(!FileManager.default.fileExists(atPath: access.storeURL.path))

        let container = try access.prepareAppStore {
            try ModelContainerFactory.makeModelContainer(url: access.storeURL)
        }
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) {
            _ = try access.extensionAuthorization(installation: "build1")
        }
        try access.markReady(installation: "build1", container: container)
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) {
            _ = try access.extensionAuthorization(installation: "build2")
        }
        let stale = try access.extensionAuthorization(installation: "build1")
        try access.markReady(installation: "build1", container: container)
        let authorization = try access.extensionAuthorization(installation: "build1")
        #expect(stale != authorization)
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) {
            try access.withExtensionWriter(installation: "build1", authorization: stale) { _ in
                Issue.record("Stale policy evaluation opened")
            }
        }
        #expect(throws: ShareRecipeStoreAccess.Failure.busy) {
            try access.withExclusiveAccess {
                try access.withExtensionWriter(installation: "build1", authorization: authorization) { _ in
                    Issue.record("Overlapping writer acquired the lock")
                }
            }
        }
    }

    @Test
    func savesAfterOwnerPreparesAndRefusesAfterInvalidation() throws {
        let fixture = makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let access = fixture.access
        let container = try access.prepareAppStore {
            try ModelContainerFactory.makeModelContainer(url: access.storeURL)
        }
        try access.markReady(installation: "build1", container: container)
        let authorization = try access.extensionAuthorization(installation: "build1")
        try access.withExtensionWriter(installation: "build1", authorization: authorization) { context in
            let draft = try RecipeFormOperations.makeDraft(
                input: .init(
                    name: "Synthetic recipe",
                    photos: [],
                    servingSize: "",
                    cookingTime: "",
                    ingredients: [.init(ingredient: "Rice", amount: "1 cup")],
                    steps: ["Cook rice"],
                    categories: ["Meal"],
                    note: ""
                )
            )
            _ = try RecipeFormOperations.createWithOutcome(context: context, draft: draft)
            try context.save()
        }
        let fresh = ModelContext(container)
        #expect(try fresh.fetchCount(FetchDescriptor<Recipe>()) == 1)

        // Failed or interrupted owner preparation must never leave readiness valid.
        try access.prepareAppStore {
            // Simulates an owner preparation attempt with no subsequent readiness publication.
        }
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) {
            try access.withExtensionWriter(installation: "build1", authorization: authorization) { _ in
                Issue.record("Invalidated marker opened")
            }
        }
    }

    @Test
    func preparesAnEmptyEvidenceDirectoryWhenNoLegacyCacheExists() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let shared = root.appendingPathComponent("shared")
        let storage = SharedRemoteUpdateStorage(destination: shared, legacy: root.appendingPathComponent("legacy"))
        #expect(try storage.prepare() == shared)
        #expect(try storage.readyDirectory() == shared)
        #expect(!FileManager.default.fileExists(atPath: shared.appendingPathComponent("snapshot.json").path))
    }

    @Test
    func preservesPriorRemoteUpdateEvidenceAndNeverReimportsIt() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let legacy = root.appendingPathComponent("legacy")
        let shared = root.appendingPathComponent("shared")
        try FileManager.default.createDirectory(at: legacy, withIntermediateDirectories: true)
        let old = legacy.appendingPathComponent("snapshot.json")
        try Data("prior-required-update".utf8).write(to: old)
        let storage = SharedRemoteUpdateStorage(destination: shared, legacy: legacy)
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) { try storage.readyDirectory() }
        #expect(try storage.prepare() == shared)
        let current = shared.appendingPathComponent("snapshot.json")
        #expect(try Data(contentsOf: current) == Data(contentsOf: old))
        try Data("newer-revision".utf8).write(to: current)
        #expect(try storage.prepare() == shared)
        #expect(try Data(contentsOf: current) == Data("newer-revision".utf8))
        #expect(try Data(contentsOf: old) == Data("prior-required-update".utf8))
    }

    private func makeFixture() -> (root: URL, access: ShareRecipeStoreAccess) {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        return (
            root,
            ShareRecipeStoreAccess(
                storeURL: root.appendingPathComponent("local.store"),
                coordinationURL: root.appendingPathComponent("coordination")
            )
        )
    }
}
#endif
