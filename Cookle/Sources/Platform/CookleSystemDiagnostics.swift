import Foundation
import MetricKit

nonisolated final class CookleSystemDiagnostics: NSObject, MXMetricManagerSubscriber, Sendable {
    private static let firstNonASCIIByte: UInt8 = 0x80
    private static let maximumStackBytes = 131_072
    private let archive = Archive()

    override init() {
        super.init()
        MXMetricManager.shared.add(self)
    }

    static func stackExcerpt(_ data: Data) -> String {
        if data.count <= maximumStackBytes {
            return String(data: data, encoding: .utf8) ?? ""
        }
        // Prefer the attributed stack when the entire tree is too large for a support attachment.
        let tree = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        let stacks = tree?["callStacks"] as? [[String: Any]]
        let attributed = stacks?.first { $0["threadAttributed"] as? Bool == true }
        let excerpt = attributed.flatMap { try? JSONSerialization.data(withJSONObject: $0, options: .sortedKeys) }
        var bytes = (excerpt ?? data).prefix(maximumStackBytes)
        while bytes.last.map({ $0 >= firstNonASCIIByte }) == true {
            bytes = bytes.dropLast()
        }
        let text = String(bytes: bytes, encoding: .utf8) ?? ""
        return text + "\n[Partial call stack]"
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        for payload in payloads {
            if let crash = payload.crashDiagnostics?.last {
                let details = [
                    "signal=\(crash.signal?.stringValue ?? "?")",
                    "exception_type=\(crash.exceptionType?.stringValue ?? "?")",
                    "exception_code=\(crash.exceptionCode?.stringValue ?? "?")"
                ].joined(separator: " ")
                record(crash, kind: .crash, payload: payload, details: details, stack: crash.callStackTree)
            }
            if let hang = payload.hangDiagnostics?.last {
                let seconds = hang.hangDuration.converted(to: .seconds).value
                record(hang, kind: .hang, payload: payload, details: "duration_s=\(seconds)", stack: hang.callStackTree)
            }
        }
    }

    func latestReports() async -> [String] {
        await archive.latestReports()
    }

    private func record(
        _ diagnostic: MXDiagnostic,
        kind: Kind,
        payload: MXDiagnosticPayload,
        details: String,
        stack: MXCallStackTree
    ) {
        let data = stack.jsonRepresentation()
        let stackText = Self.stackExcerpt(data)
        let period = "\(payload.timeStampBegin.formatted(.iso8601)) – \(payload.timeStampEnd.formatted(.iso8601))"
        let metadata = diagnostic.metaData
        let version = diagnostic.applicationVersion
        let text = [
            "\(kind.rawValue)  \(period)",
            "version=\(version) build=\(metadata.applicationBuildVersion) os=\(metadata.osVersion)",
            details,
            stackText
        ].joined(separator: "\n")
        let report = Entry(date: payload.timeStampEnd, text: text)
        Task { [archive] in await archive.store(report, for: kind) }
    }

    deinit {
        MXMetricManager.shared.remove(self)
    }
}

private extension CookleSystemDiagnostics {
    nonisolated enum Kind: String, CaseIterable {
        case crash
        case hang
    }

    nonisolated struct Entry: Codable {
        let date: Date
        let text: String
    }

    actor Archive {
        private let directory = URL.cachesDirectory.appending(component: "CookleDiagnostics")

        func store(_ entry: Entry, for kind: Kind) {
            if let previous = read(kind), previous.date > entry.date {
                return
            }
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try? JSONEncoder().encode(entry).write(to: url(for: kind), options: .atomic)
        }

        func latestReports() -> [String] {
            Kind.allCases.compactMap { read($0)?.text }
        }

        private func read(_ kind: Kind) -> Entry? {
            guard let data = try? Data(contentsOf: url(for: kind)) else {
                return nil
            }
            return try? JSONDecoder().decode(Entry.self, from: data)
        }

        private func url(for kind: Kind) -> URL {
            directory.appending(component: kind.rawValue + ".json")
        }
    }
}
