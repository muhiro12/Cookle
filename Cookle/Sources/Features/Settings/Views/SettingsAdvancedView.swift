import MHUI
import SwiftUI

struct SettingsAdvancedView: View {
    @State private var isDebugPresented = false

    var body: some View {
        List {
            MHContainerContent {
                Section {
                    Button {
                        isDebugPresented = true
                    } label: {
                        Text("Debug")
                            .cookleButtonRowContent()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .cookleGroupedListStyle()
        .mhListChrome(.native)
        .navigationTitle(Text("Advanced"))
        .cookleDetailPresentation(isPresented: $isDebugPresented) {
            DebugNavigationView()
        }
    }
}
