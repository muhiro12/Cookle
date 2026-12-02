import MHPlatform
import MHUI
import StoreKit
import SwiftUI

struct StoreListView: View {
    @Environment(MHAppRuntime.self)
    private var appRuntime

    var body: some View {
        List {
            if let policyURL = CooklePrivacyConfiguration.policyURL {
                appRuntime.subscriptionSectionView()
                    .subscriptionStorePolicyDestination(url: policyURL, for: .privacyPolicy)
            } else {
                appRuntime.subscriptionSectionView()
            }
        }
        .mhListChrome(.native)
        .navigationTitle(Text("Subscription"))
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    NavigationStack {
        StoreListView()
    }
}
