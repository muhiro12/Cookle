import Foundation
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

enum RecipeTextImporter {
    static func recognize(in data: Data) async throws -> String {
        try await Task.detached(priority: .userInitiated) {
            #if os(iOS)
            let decoded = UIImage(data: data)
            #elseif os(macOS)
            let decoded = NSImage(data: data)
            #endif
            guard let image = decoded else {
                throw RecipeTextImportError.imageDecodingFailed
            }

            let recognizedText: String
            do {
                recognizedText = try TextRecognitionService.recognize(in: image)
            } catch {
                throw RecipeTextImportError.textRecognitionFailed
            }

            let trimmedText = recognizedText.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            guard trimmedText.isEmpty == false else {
                throw RecipeTextImportError.noRecognizedText
            }
            return trimmedText
        }.value
    }
}
