#if os(iOS)
import AppIntents
import SwiftUI
import TipKit

struct ShortcutsLinkSection: View {
    private let tip: (any Tip)?

    var body: some View {
        Section {
            if let tip {
                TipView(tip)
            }
            ShortcutsLink()
                .shortcutsLinkStyle(.automaticOutline)
                .frame(maxWidth: .infinity)
                .listRowBackground(EmptyView())
        }
    }

    init(tip: (any Tip)? = nil) {
        self.tip = tip
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    ShortcutsLinkSection()
}
#endif
