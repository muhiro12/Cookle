import Foundation
import SwiftUI
import UniformTypeIdentifiers

nonisolated struct CookleDataArchiveDocument: FileDocument {
    enum Format {
        case package
        case packageWithoutPhotos
        case recordsJSON

        var contentType: UTType {
            self == .recordsJSON ? .json : .cookleData
        }
    }

    static let readableContentTypes = [UTType]()

    static let writableContentTypes: [UTType] = [
        .cookleData,
        .json
    ]

    static var importableContentTypes: [UTType] {
        writableContentTypes
    }

    let archivePackage: CookleDataArchivePackage
    let suggestedFilename: String
    let format: Format

    init(archivePackage: CookleDataArchivePackage, format: Format = .package, exportDate: Date = .now) {
        self.format = format
        self.archivePackage = archivePackage
        let formatter = DateFormatter()
        formatter.locale = .init(identifier: "en_US_POSIX")
        formatter.calendar = .init(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ssZ"
        let fileExtension = format == .recordsJSON ? "json" : "cookle"
        suggestedFilename = "Cookle-Export-\(formatter.string(from: exportDate)).\(fileExtension)"
    }

    init(configuration _: ReadConfiguration) throws {
        throw CocoaError(.featureUnsupported)
    }

    func fileWrapper(configuration _: WriteConfiguration) throws -> FileWrapper {
        if format == .recordsJSON {
            return .init(regularFileWithContents: archivePackage.manifestData)
        }
        let manifest = FileWrapper(regularFileWithContents: archivePackage.manifestData)
        if format == .packageWithoutPhotos {
            return .init(directoryWithFileWrappers: [CookleDataArchivePackage.manifestFilename: manifest])
        }

        var photoWrappers = [String: FileWrapper]()
        for photoFile in archivePackage.photoFiles {
            guard photoWrappers.updateValue(
                .init(regularFileWithContents: photoFile.data),
                forKey: photoFile.filename
            ) == nil else {
                throw CocoaError(.fileWriteFileExists)
            }
        }

        // Released V1 readers require photos/ even when the library has no photos.
        return .init(
            directoryWithFileWrappers: [
                CookleDataArchivePackage.manifestFilename: manifest,
                CookleDataArchivePackage.photosDirectoryName: .init(
                    directoryWithFileWrappers: photoWrappers
                )
            ]
        )
    }
}
