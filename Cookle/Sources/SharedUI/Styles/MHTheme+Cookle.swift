import MHUI
import SwiftUI

extension MHTheme {
    // Resolving SF Symbols for sample photos before the first scene can leave
    // Color.accentColor at system blue. Read the app's accent asset directly.
    static let cookle = MHTheme.standard(accent: .asset(.accent))
}
