//
//  CookleApp.swift
//  Cookle
//
//  Created by Hiromu Nakano on 2024/05/20.
//

#if os(iOS)
import ActivityKit
#endif
import MHPlatform
import MHUI
import SwiftUI

#if !os(macOS)
@main
#endif
struct CookleApp: App {
    #if os(macOS)
    private static let defaultWindowWidth: CGFloat = 1_000
    private static let defaultWindowHeight: CGFloat = 720
    #endif

    #if os(iOS)
    @UIApplicationDelegateAdaptor(CookleNotificationAppDelegate.self)
    private var notificationAppDelegate
    #else
    @NSApplicationDelegateAdaptor(CookleNotificationAppDelegate.self)
    private var notificationAppDelegate
    #endif

    @AppStorage(\.usesSimpleAppearance)
    private var usesSimpleAppearance
    @AppStorage(\.isICloudOn)
    private var isICloudOn
    @AppStorage(\.isSubscribeOn)
    private var isSubscribeOn
    @AppStorage(\.lastLaunchedAppVersion, default: "")
    private var lastLaunchedAppVersion

    @State private var bootstrapModel: CookleAppBootstrapModel

    var body: some Scene {
        WindowGroup {
            sceneContent
                .mhTheme(.cookle)
                .mhPresentation(usesSimpleAppearance ? .plain : .automatic)
        }
        #if os(macOS)
        .defaultSize(width: Self.defaultWindowWidth, height: Self.defaultWindowHeight)
        #endif
    }

    @ViewBuilder private var sceneContent: some View {
        if let appAssembly = bootstrapModel.appAssembly {
            rootView(appAssembly: appAssembly)
        } else {
            CookleStartupView(
                failureMessage: bootstrapModel.failureMessage,
                openWithoutICloud: recoveryAction
            ) {
                bootstrapModel.retryStartup()
            }
            .environment(bootstrapModel.logging)
        }
    }

    private var isICloudSyncRequested: Bool {
        #if DEBUG
        false
        #else
        isSubscribeOn && isICloudOn
        #endif
    }

    private var recoveryAction: (() -> Void)? {
        guard isICloudSyncRequested else {
            return nil
        }
        return {
            isICloudOn = false
            bootstrapModel.retryStartup()
        }
    }

    @MainActor
    init() {
        // Navigation bars, text inputs, and tab bars read these UIKit defaults
        // when they are created, so they have to be configured before any
        // scene builds its hierarchy.
        #if os(iOS)
        MHTheme.cookle.configureNativeAppearance()
        #endif

        #if DEBUG
        if CookleCaptureConfiguration.isEnabled {
            let model = CookleAppBootstrapModel(logging: .preview())
            _bootstrapModel = State(wrappedValue: model)
            model.start(notificationAppDelegate: notificationAppDelegate)
            return
        }
        #endif

        // Must happen here, not in the scene: an App Intent can launch this
        // process without a scene, and its dependencies have to be registered
        // before `perform()` runs.
        if let domainName = Bundle.main.bundleIdentifier {
            CooklePreferences.migrateSuggestionNotificationMode(domainName: domainName)
        }
        let model = CookleAppBootstrapModel()
        _bootstrapModel = State(wrappedValue: model)
        model.start(notificationAppDelegate: notificationAppDelegate)

        // Previously scheduled notifications still fire once. End obsolete
        // Live Activities without changing recipe suggestion notifications.
        #if os(iOS)
        Task {
            for activity in Activity<CookingTimerActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        #endif
        updateLastLaunchedVersion()
    }

    @ViewBuilder
    func rootView(appAssembly: CookleAppAssembly) -> some View {
        #if DEBUG
        if CookleCaptureConfiguration.isEnabled {
            MainView()
                .cooklePreviewAppAssembly(appAssembly)
        } else {
            liveRootView(appAssembly: appAssembly)
        }
        #else
        liveRootView(appAssembly: appAssembly)
        #endif
    }

    func liveRootView(appAssembly: CookleAppAssembly) -> some View {
        MainView()
            .id(ObjectIdentifier(appAssembly))
            .cookleAppAssembly(appAssembly)
    }

    func updateLastLaunchedVersion() {
        if let currentAppVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
            lastLaunchedAppVersion = currentAppVersion
        }
    }
}
