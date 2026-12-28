import UniformTypeIdentifiers

extension UTType {
    /// A Cookle data export: a package holding `manifest.json` and optional photo files.
    #if DEBUG
    nonisolated static let cookleData = UTType(
        importedAs: "com.muhiro12.Cookle.data",
        conformingTo: .package
    )
    #else
    nonisolated static let cookleData = UTType(
        exportedAs: "com.muhiro12.Cookle.data",
        conformingTo: .package
    )
    #endif
}
