import Foundation
import UIKit

@MainActor
enum CookleSamplePhotos {
    static func load(directoryURL: URL? = nil) -> [SamplePhotoAsset: Data] {
        SamplePhotoAsset.allCases.reduce(into: [:]) { photos, asset in
            if let directoryURL,
               let data = try? Data(contentsOf: directoryURL.appending(path: asset.fileName)),
               !data.isEmpty {
                photos[asset] = data
            } else if let image = UIImage(systemName: asset.fallbackSystemImageName) ?? UIImage(systemName: "photo") {
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
                photos[asset] = renderer.pngData { _ in
                    image.withTintColor(.systemOrange, renderingMode: .alwaysOriginal).draw(at: .zero)
                }
            }
        }
    }
}
