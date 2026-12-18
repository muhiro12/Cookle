//
//  CookleWatchApp.swift
//  Cookle
//
//  Created by Hiromu Nakano on 2026/04/18.
//

import SwiftUI

@main
struct CookleWatchApp: App {
    @StateObject private var recipeStore: WatchRecipeStore

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(recipeStore)
        }
    }

    init() {
        #if DEBUG
        if WatchCaptureConfiguration.isEnabled {
            _recipeStore = .init(
                wrappedValue: .init(
                    sample: WatchCaptureConfiguration.recipe
                )
            )
            return
        }
        #endif
        _recipeStore = .init(
            wrappedValue: .init()
        )
    }
}
