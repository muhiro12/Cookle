import SwiftUI

#if os(macOS)
struct CookleEditModeKey: EnvironmentKey {
    static let defaultValue: Binding<CookleEditMode>? = nil
}
#endif
