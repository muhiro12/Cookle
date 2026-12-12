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
        try access.markReady(installation: "build1", container: container, policyDigest: nil)
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) {
            _ = try access.extensionAuthorization(installation: "build2")
        }
        let stale = try access.extensionAuthorization(installation: "build1")
        try access.markReady(installation: "build1", container: container, policyDigest: nil)
        let authorization = try access.extensionAuthorization(installation: "build1")
        #expect(stale.generation != authorization.generation)
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) {
            try access.withExtensionWriter(installation: "build1", authorization: stale.generation) { _ in
                Issue.record("Stale policy evaluation opened")
            }
        }
        #expect(throws: ShareRecipeStoreAccess.Failure.busy) {
            try access.withExclusiveAccess {
                try access.withExtensionWriter(installation: "build1", authorization: authorization.generation) { _ in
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
        try seedReleasedRecipe(at: access.storeURL)
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) {
            _ = try access.extensionAuthorization(installation: "build1")
        }
        let container = try access.prepareAppStore {
            try ModelContainerFactory.makeModelContainer(url: access.storeURL)
        }
        let owner = container.mainContext
        let category = try CookleLibrary.Category.create(context: owner, value: "Meal")
        try owner.save()
        let tagReview = TagOperations.deletionReview(for: category)
        let archive = try CookleDataArchiveService.makeArchive(context: owner)
        let replacement = try DataMaintenanceOperations.replacementReview(for: archive, context: owner)
        try access.markReady(installation: "build1", container: container, policyDigest: nil)
        let authorization = try access.extensionAuthorization(installation: "build1")
        try access.withExtensionWriter(installation: "build1", authorization: authorization.generation) { context in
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
        #expect(throws: CookleDataImportError.replacementReviewChanged) {
            try DataMaintenanceOperations.replaceAllData(with: archive, review: replacement, context: owner)
        }
        #expect(throws: ReviewedMutationError.impactChanged) {
            try TagOperations.deleteWithOutcome(context: owner, reviewed: tagReview)
        }
        let reopened = try ModelContainerFactory.makeModelContainer(url: access.storeURL)
        let names = try reopened.mainContext.fetch(.recipes(.all)).map(\.name).sorted()
        #expect(names == ["Existing recipe", "Synthetic recipe"])

        // Failed or interrupted owner preparation must never leave readiness valid.
        try access.prepareAppStore {
            // Simulates an owner preparation attempt with no subsequent readiness publication.
        }
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) {
            try access.withExtensionWriter(installation: "build1", authorization: authorization.generation) { _ in
                Issue.record("Invalidated marker opened")
            }
        }
    }

    @Test
    func mirrorsCurrentEvidenceWithoutChangingTheAppStore() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let app = root.appendingPathComponent("app")
        let shared = root.appendingPathComponent("shared")
        let storage = SharedRemoteUpdateStorage(destination: shared, source: app, appIdentifier: "test.cookle")
        let path = "test.cookle/6483363226/jp/snapshot.json"
        let original = app.appendingPathComponent(path)
        let mirror = shared.appendingPathComponent(path)
        #expect(try storage.refreshMirror() == nil)
        try storage.validateMirror(digest: nil)
        try FileManager.default.createDirectory(
            at: original.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try Data("synthetic-policy".utf8).write(to: original)
        let digest = try #require(try storage.refreshMirror())
        try storage.validateMirror(digest: digest)
        #expect(try Data(contentsOf: mirror) == Data(contentsOf: original))
        try Data("newer-policy".utf8).write(to: original)
        let newer = try #require(try storage.refreshMirror())
        #expect(digest != newer)
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) { try storage.validateMirror(digest: digest) }
        try FileManager.default.removeItem(at: mirror)
        #expect(throws: ShareRecipeStoreAccess.Failure.notPrepared) { try storage.validateMirror(digest: newer) }
        #expect(try Data(contentsOf: original) == Data("newer-policy".utf8))
        _ = try storage.refreshMirror()
        try FileManager.default.removeItem(at: original)
        #expect(try storage.refreshMirror() == nil)
        try storage.validateMirror(digest: nil)
    }

    private func seedReleasedRecipe(at url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let legacy = try ModelContainer(
            for: Schema(ReleasedSchemaV0.models),
            configurations: .init(url: url, cloudKitDatabase: .none)
        )
        let prior = ReleasedSchemaV0.Recipe()
        legacy.mainContext.insert(prior)
        prior.name = "Existing recipe"
        try legacy.mainContext.save()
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
