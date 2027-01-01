import CookleLibrary
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif
import WidgetKit

enum RecipeWidgetImageLoader {
    private enum Layout {
        static let smallWidgetMaxPixelSize = 340
        static let mediumWidgetMaxPixelSize = 720
    }

    static func makeImage(from imageData: Data, family widgetFamily: WidgetFamily) -> RecipeWidgetImage? {
        guard let image = PhotoImageProcessor.downsampledImage(
            from: imageData,
            maximumPixelSize: maximumPixelSize(
                family: widgetFamily
            )
        ) else {
            return nil
        }
        #if os(iOS)
        return .init(cgImage: image)
        #else
        return .init(cgImage: image, size: .zero)
        #endif
    }

    private static func maximumPixelSize(family widgetFamily: WidgetFamily) -> Int {
        switch widgetFamily {
        case .systemSmall:
            return Layout.smallWidgetMaxPixelSize
        case .systemMedium:
            return Layout.mediumWidgetMaxPixelSize
        default:
            return Layout.mediumWidgetMaxPixelSize
        }
    }
}
