import CookleLibrary
import Foundation
import MHRemoteUpdate
import WidgetKit

/// Save only an explicitly reviewed recipe into the app's prepared local DB.
@MainActor
enum ShareRecipeSaveOperations {
    static func create(draft: RecipeFormDraft) async throws {
        let pluginsURL = Bundle.main.bundleURL.deletingLastPathComponent()
        guard pluginsURL.lastPathComponent == "PlugIns" else {
            throw ShareRecipeStoreAccess.Failure.unavailable
        }
        #if os(macOS)
        let contentsURL = pluginsURL.deletingLastPathComponent()
        guard contentsURL.lastPathComponent == "Contents" else {
            throw ShareRecipeStoreAccess.Failure.unavailable
        }
        let appURL = contentsURL.deletingLastPathComponent()
        #else
        let appURL = pluginsURL.deletingLastPathComponent()
        #endif
        guard appURL.pathExtension == "app", let appBundle = Bundle(url: appURL),
              let appIdentifier = appBundle.bundleIdentifier,
              Bundle.main.bundleIdentifier == appIdentifier + ".ShareExtension" else {
            throw ShareRecipeStoreAccess.Failure.unavailable
        }

        let installation = try ShareRecipeStoreAccess.installationIdentity(bundle: appBundle)
        let access = try ShareRecipeStoreAccess.production()
        let authorization = try access.extensionAuthorization(installation: installation)
        #if DEBUG
        let updates = RemoteUpdateOperations()
        #else
        let storage = try SharedRemoteUpdateStorage.production(appBundle: appBundle)
        let controller = try storage.retainedController(appBundle: appBundle)
        // Refuse unreadable policy rather than treating a failed cache read as
        // ordinary offline unavailability in this separate process.
        try await controller.restore()
        let updates = RemoteUpdateOperations(controller: controller)
        #endif
        let effects = try await CookleMutationWorkflow.performMutation(updates: updates) {
            try Task.checkCancellation()
            guard updates.evaluation?.restorationError == nil else {
                throw ShareRecipeStoreAccess.Failure.notPrepared
            }
            return try access.withExtensionWriter(
                installation: installation,
                authorization: authorization.generation
            ) { context in
                #if !DEBUG
                try storage.validateMirror(digest: authorization.policyDigest)
                #endif
                let outcome = try CookleMutationWorkflow.saveChanges(context: context) {
                    try RecipeFormOperations.createWithOutcome(context: context, draft: draft)
                }
                return outcome.effects
            }
        }
        if effects.contains(.recipeDataChanged) {
            WidgetCenter.shared.reloadTimelines(ofKind: CookleWidgetKind.recipe)
        }
        // The owning app refreshes suggestions, Spotlight and Watch data on
        // activation, as for recipes that arrive from another iCloud device.
    }
}
