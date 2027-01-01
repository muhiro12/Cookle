import SwiftUI

#if os(macOS)
enum CookleEditMode {
    case inactive
    case active
    case transient

    var isEditing: Bool {
        self != .inactive
    }
}
#endif
