@testable import CookleLibrary
import Foundation
import SwiftData

/// Core Data may retain SQLite handles after a ModelContainer leaves scope.
/// Keep each disposable fixture until the test process exits; verification
/// removes only emitted roots after the assigned Simulator has shut down.
func persistentTestDirectory(fileManager: FileManager) throws -> URL {
    let directory = fileManager.temporaryDirectory.appendingPathComponent(
        "CookleLibraryTests-" + UUID().uuidString,
        isDirectory: true
    )
    try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    print("CookleLibrary persistent fixture directory: " + directory.path)
    return directory
}

@MainActor
func withDiskStore(_ body: (URL) throws -> Void) throws {
    let directory = try persistentTestDirectory(fileManager: .default)
    try body(directory.appendingPathComponent("store.sqlite"))
}

@MainActor
func makeContext(at url: URL) throws -> ModelContext {
    let container = try ModelContainerFactory.makeModelContainer(
        url: url,
        cloudKitDatabase: .none
    )
    let context = ModelContext(container)
    context.autosaveEnabled = false
    return context
}
