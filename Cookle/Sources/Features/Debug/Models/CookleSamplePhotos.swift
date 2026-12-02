import Foundation
import UIKit

@MainActor
enum CookleSamplePhotos {
    private static let placeholderPointSize: CGFloat = 128

    static func load(directoryURL: URL? = nil) -> [SamplePhotoAsset: Data] {
        SamplePhotoAsset.allCases.reduce(into: [:]) { photos, asset in
            if let directoryURL,
               let data = try? Data(contentsOf: directoryURL.appending(path: asset.fileName)),
               !data.isEmpty {
                photos[asset] = data
            } else {
                photos[asset] = placeholder(for: asset)
            }
        }
    }

    private static func placeholder(for asset: SamplePhotoAsset) -> Data? {
        let configuration = UIImage.SymbolConfiguration(pointSize: placeholderPointSize)
        guard let image = UIImage(systemName: asset.fallbackSystemImageName, withConfiguration: configuration)
                ?? UIImage(systemName: "photo", withConfiguration: configuration) else {
            return nil
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.pngData { _ in
            image.withTintColor(.systemOrange, renderingMode: .alwaysOriginal).draw(at: .zero)
        }
    }
}
