import CookleLibrary
import Foundation
import MHPlatform
import Observation
import OSLog
import SwiftUI

@MainActor
@Observable
final class CookleAppLogging {
    private static let responsivenessInterval = Duration.seconds(1)
    private static let reportableDelaySeconds = 2
    nonisolated private static let subsystem = Bundle.main.bundleIdentifier ?? "com.muhiro12.Cookle"
    nonisolated static let snapshotStorageDescriptors = MHLogSnapshotStorageDescriptors(
        current: .init(
            storageKey: CookleUserDefaultsKeys.Standard.currentLogSnapshot.rawValue,
            defaultSelection: .standard
        ),
        previous: .init(
            storageKey: CookleUserDefaultsKeys.Standard.previousLogSnapshot.rawValue,
            defaultSelection: .standard
        )
    )

    let bootstrap: MHLoggingBootstrap
    let supportLog: CookleSupportLog?
    private let supportFactory: MHLoggerFactory?
    let systemDiagnostics: CookleSystemDiagnostics?

    init(
        bootstrap: MHLoggingBootstrap,
        supportLog: CookleSupportLog? = nil,
        supportFactory: MHLoggerFactory? = nil,
        systemDiagnostics: CookleSystemDiagnostics? = nil
    ) {
        self.bootstrap = bootstrap
        self.supportFactory = supportFactory
        self.supportLog = supportLog
        self.systemDiagnostics = systemDiagnostics
    }

    static func live() -> CookleAppLogging {
        let snapshotStore = MHPreferenceStore(
            selection: .standard
        )
        #if DEBUG
        let configuration = MHLoggingBootstrap(
            diagnosticModePreference: .diagnosticMode,
            preferenceStore: snapshotStore,
            policy: .init(minimumLevel: .info, maximumInMemoryEvents: MHLogPolicy.debugDefault.maximumInMemoryEvents),
            subsystem: subsystem,
            snapshotStorageDescriptors: snapshotStorageDescriptors
        )
        return .init(bootstrap: configuration, systemDiagnostics: .init())
        #else
        let configuration = MHLoggingBootstrap(
            diagnosticModePreference: .diagnosticMode,
            preferenceStore: snapshotStore,
            policy: .releaseDefault
        )
        let archive = CookleSupportLog(store: snapshotStore, descriptors: snapshotStorageDescriptors)
        // The default OSLog sink publishes full metadata. Filter at the single distribution sink first.
        let factory = MHLoggerFactory(
            policy: .releaseDefault,
            subsystem: subsystem,
            sinks: [archive],
            runtimeState: .init(captureMinimumLevel: configuration.captureLevel)
        )
        return .init(bootstrap: configuration, supportLog: archive, supportFactory: factory, systemDiagnostics: .init())
        #endif
    }

    static func preview() -> CookleAppLogging {
        .init(
            bootstrap: .init(
                diagnosticModePreference: .diagnosticMode,
                preferenceStore: .init(selection: .suite("Cookle.Diagnostics.Preview")),
                policy: .init(
                    minimumLevel: .info,
                    maximumInMemoryEvents: MHLogPolicy.debugDefault.maximumInMemoryEvents
                ),
                subsystem: subsystem
            )
        )
    }

    func setDiagnosticModeEnabled(_ enabled: Bool) {
        bootstrap.setDiagnosticModeEnabled(enabled)
        supportFactory?.runtimeState?.captureMinimumLevel = bootstrap.captureLevel
    }

    func recordSettings(_ event: SettingsPresentationEvent, horizontalSizeClass: CookleHorizontalSizeClass? = nil) {
        var metadata = [String: String]()
        if bootstrap.isDiagnosticModeEnabled, let horizontalSizeClass {
            switch horizontalSizeClass {
            case .compact:
                metadata["horizontal_size_class"] = "compact"
            case .regular:
                metadata["horizontal_size_class"] = "regular"
            @unknown default:
                break
            }
        }
        recordMilestone(category: "SettingsPresentation", message: event.rawValue, metadata: metadata)
    }

    func measureSettingsResponsiveness() async {
        let clock = SuspendingClock()
        while !Task.isCancelled {
            let deadline = clock.now.advanced(by: Self.responsivenessInterval)
            do {
                try await clock.sleep(until: deadline)
            } catch {
                return
            }
            let delay = deadline.duration(to: clock.now)
            if !Task.isCancelled, delay >= .seconds(Self.reportableDelaySeconds) {
                let milliseconds = Int64(delay / .milliseconds(1))
                recordMilestone(
                    category: "SettingsPresentation",
                    message: SettingsPresentationEvent.delayed.rawValue,
                    metadata: ["duration_ms": milliseconds.description]
                )
            }
        }
    }

    func recordStartup() {
        recordMilestone(
            category: "AppStartup",
            message: "app startup began",
            metadata: CookleDiagnosticReport.versionMetadata
        )
    }

    private func recordMilestone(category: String, message: String, metadata: [String: String] = [:]) {
        var fields = metadata
        fields["diagnostic_mode"] = bootstrap.isDiagnosticModeEnabled ? "on" : "off"
        if let supportLog {
            Logger(subsystem: Self.subsystem, category: category).notice("\(message, privacy: .public)")
            let event = MHLogEvent(
                level: .notice,
                subsystem: Self.subsystem,
                category: category,
                message: message,
                source: .init(file: #fileID, function: #function, line: #line),
                metadata: fields
            )
            Task.detached { await supportLog.append(event) }
        } else {
            logger(category: category).notice(message, metadata: fields)
        }
    }

    func logger(
        category: String,
        source: String = #fileID
    ) -> MHLogger {
        supportFactory?.logger(category: category, source: source)
            ?? bootstrap.logger(category: category, source: source)
    }
}
