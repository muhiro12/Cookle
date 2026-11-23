import Foundation
import SwiftUI
import UniformTypeIdentifiers

nonisolated struct CookleDataArchiveDocument: FileDocument {
    static let readableContentTypes = [UTType]()

    static let writableContentTypes: [UTType] = [
        .cookleData
    ]

    static var importableContentTypes: [UTType] {
        [
            .cookleData
        ]
    }

    let archivePackage: CookleDataArchivePackage
    let suggestedFilename: String

    init(archivePackage: CookleDataArchivePackage, exportDate: Date = .now) {
        self.archivePackage = archivePackage
        let formatter = DateFormatter()
        formatter.locale = .init(identifier: "en_US_POSIX")
        formatter.calendar = .init(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ssZ"
        suggestedFilename = "Cookle-Export-\(formatter.string(from: exportDate)).cookle"
    }

    init(configuration _: ReadConfiguration) throws {
        throw CocoaError(.featureUnsupported)
    }

    func fileWrapper(configuration _: WriteConfiguration) throws -> FileWrapper {
        var photoWrappers = [String: FileWrapper]()
        for photoFile in archivePackage.photoFiles {
            guard photoWrappers.updateValue(
                .init(regularFileWithContents: photoFile.data),
                forKey: photoFile.filename
            ) == nil else {
                throw CocoaError(.fileWriteFileExists)
            }
        }

        return .init(
            directoryWithFileWrappers: [
                CookleDataArchivePackage.manifestFilename: .init(
                    regularFileWithContents: archivePackage.manifestData
                ),
                CookleDataArchivePackage.photosDirectoryName: .init(
                    directoryWithFileWrappers: photoWrappers
                )
            ]
        )
    }
}
