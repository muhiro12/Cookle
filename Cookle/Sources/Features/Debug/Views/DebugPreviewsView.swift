#if DEBUG
//
//  DebugPreviewsView.swift
//  Cookle Playgrounds
//
//  Created by Hiromu Nakano on 9/17/24.
//

import MHPlatform
import MHUI
import SwiftUI

struct DebugPreviewsView: View {
    @Environment(MHAppRuntime.self)
    private var appRuntime

    var body: some View {
        List {
            appRuntime.subscriptionSectionView()
            AdvertisementSection(.media)
            AdvertisementSection(.compact)
            #if os(iOS)
            ShortcutsLinkSection()
            #endif
        }
        .mhListChrome(.native)
        .navigationTitle(Text("Previews"))
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    NavigationStack {
        DebugPreviewsView()
    }
}

#endif
