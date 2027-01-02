import Foundation
#if os(iOS)
import UIKit
typealias RecipeWidgetImage = UIImage
#elseif os(macOS)
import AppKit
typealias RecipeWidgetImage = NSImage
#endif
import WidgetKit

struct RecipeEntry: TimelineEntry {
    let date: Date
    let titleText: String
    let image: RecipeWidgetImage?
    let deepLinkURL: URL?
}
