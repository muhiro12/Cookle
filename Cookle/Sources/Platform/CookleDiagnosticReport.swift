import CoreTransferable
import Foundation
import MHPlatform
#if os(iOS)
import UIKit
#endif
import UniformTypeIdentifiers

nonisolated struct CookleDiagnosticReport: Transferable {
    static let maximumEvents = 200

    private static let maximumMetadataLength = 32

    private static let safeMessages: Set<String> = [
        "app startup began", "app startup failed", "iCloud store configuration applied",
        "remote update evaluated", "remote update preparation failed", "remote update configuration failed",
        "remote update evidence could not be refreshed", "announcement reminder could not be scheduled",
        "deep-link route parse failed", "failed to record opened recipe", "notification plan build failed",
        "notification request apply finished with failures", "recipe draft build failed", "recipe save failed"
    ]

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .plainText) { report in
            Data(report.text.utf8)
        }
        .suggestedFileName("Cookle-Diagnostics.txt")
    }

    @MainActor static var versionMetadata: [String: String] {
        #if os(iOS)
        let osVersion = UIDevice.current.systemVersion
        #elseif os(macOS)
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let osVersion = "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
        #endif
        return [
            "version": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?",
            "build": Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?",
            "os": osVersion
        ]
    }

    let text: String

    @MainActor
    init(logging: CookleAppLogging) async {
        let version = Self.versionMetadata
        #if os(macOS)
        let platform = "macOS"
        #else
        let platform = "iOS"
        #endif
        var lines = [
            "Cookle \(version["version"] ?? "?") (\(version["build"] ?? "?")) · \(platform) \(version["os"] ?? "?")",
            Date.now.formatted(.iso8601)
        ]
        for scope in [MHLogSessionScope.previous, .current] {
            let events: [MHLogEvent]
            if let supportLog = logging.supportLog {
                events = await supportLog.events(in: scope)
            } else {
                events = await logging.bootstrap.events(in: scope, matching: .init(limit: Self.maximumEvents))
            }
            lines.append("\n[\(scope.title)]")
            lines.append(contentsOf: events.map(Self.supportLine))
            if events.isEmpty {
                lines.append("No recorded events.")
            }
        }
        if let diagnostics = await logging.systemDiagnostics?.latestReports(), !diagnostics.isEmpty {
            lines.append("\n[MetricKit]")
            lines.append(contentsOf: diagnostics)
        }
        text = lines.joined(separator: "\n")
    }

    // Older snapshots may contain recipe text, identifiers, URLs and localized errors.
    // Project only known technical fields before forming either the preview or the attachment.
    static func supportEvent(_ event: MHLogEvent) -> MHLogEvent {
        var message = ""
        if event.category == "SettingsPresentation", let stage = SettingsPresentationEvent(rawValue: event.message) {
            message = stage.rawValue
        } else if safeMessages.contains(event.message) {
            message = event.message
        }
        var metadata = [String: String]()
        let numericKeys = [
            "version", "build", "os", "duration_ms", "error_code", "prepared_request_count", "failed_request_count"
        ]
        for key in numericKeys {
            if let value = event.metadata[key], !value.isEmpty, value.count <= maximumMetadataLength,
               value.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == "." || $0 == "-") }) {
                metadata[key] = value
            }
        }
        if let mode = event.metadata["diagnostic_mode"], ["on", "off"].contains(mode) {
            metadata["diagnostic_mode"] = mode
            if mode == "on", let size = event.metadata["horizontal_size_class"], ["compact", "regular"].contains(size) {
                metadata["horizontal_size_class"] = size
            }
        }
        return .init(
            level: event.level,
            subsystem: event.subsystem,
            category: event.category,
            message: message,
            source: event.source,
            timestamp: event.timestamp,
            metadata: metadata
        )
    }

    private static func supportLine(_ rawEvent: MHLogEvent) -> String {
        let event = supportEvent(rawEvent)
        return [
            event.timestamp.formatted(.iso8601.time(includingFractionalSeconds: true)),
            event.level.name, event.category, "\(event.source.function):\(event.source.line)",
            event.message, event.metadataLine
        ].filter { !$0.isEmpty }.joined(separator: "  ")
    }
}
