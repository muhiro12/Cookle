#if DEBUG
import Foundation
import SwiftData

@MainActor
enum CookleDevelopmentStore {
    // Set false before creating a fresh development store to inspect empty states.
    static let automaticallyInsertsSamples = true

    static func open() throws -> ModelContainer {
        try DevelopmentSampleOperations.openDevelopmentStore(
            automaticallyInsertsSamples: automaticallyInsertsSamples
        ) {
            CookleSamplePhotos.load()
        }
    }

    static func allowsMutations(_ container: ModelContainer) -> Bool {
        DevelopmentSampleOperations.allowsMutations(container: container)
    }

    static func requireMutationAccess(_ container: ModelContainer) throws {
        guard allowsMutations(container) else {
            throw DevelopmentSampleOperations.SampleError.unsafeStore
        }
    }

    static func insertSamples(context: ModelContext) throws {
        try DevelopmentSampleOperations.insert(
            context: context,
            baseDate: .now,
            photoData: CookleSamplePhotos.load()
        )
    }
}
#endif
