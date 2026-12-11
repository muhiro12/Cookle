import Foundation
import MHPlatform

/// Keep the existing snapshot format so an update can include the preceding build's events.
actor CookleSupportLog: MHLogSink {
    nonisolated private struct Snapshot: Codable, Sendable {
        let sessionIdentifier: UUID
        let events: [MHLogEvent]
    }

    private let sessionIdentifier = UUID()
    private let store: MHPreferenceStore
    private let currentKey: MHCodablePreferenceDescriptor<Snapshot>
    private let previousKey: MHCodablePreferenceDescriptor<Snapshot>
    private var previousEvents = [MHLogEvent]()
    private var currentEvents = [MHLogEvent]()
    private var loaded = false

    init(store: MHPreferenceStore, descriptors: MHLogSnapshotStorageDescriptors) {
        self.store = store
        currentKey = .init(storageKey: descriptors.current.storageKey, defaultSelection: .standard)
        previousKey = .init(storageKey: descriptors.previous.storageKey, defaultSelection: .standard)
    }

    func write(_ event: MHLogEvent) async {
        let projected = CookleDiagnosticReport.supportEvent(event)
        append(projected)
        await MHOSLogSink().write(projected)
    }

    func append(_ event: MHLogEvent) {
        loadPreviousSession()
        currentEvents.append(event)
        let excess = currentEvents.count - CookleDiagnosticReport.maximumEvents
        if excess > 0 {
            currentEvents.removeFirst(excess)
        }
        store.setCodable(Snapshot(sessionIdentifier: sessionIdentifier, events: currentEvents), for: currentKey)
    }

    func events(in scope: MHLogSessionScope) -> [MHLogEvent] {
        loadPreviousSession()
        return (scope == .previous ? previousEvents : currentEvents).sorted { $0.timestamp < $1.timestamp }
    }

    private func loadPreviousSession() {
        guard !loaded else {
            return
        }
        loaded = true
        if let snapshot = store.codable(for: currentKey) ?? store.codable(for: previousKey) {
            previousEvents = snapshot.events
                .suffix(CookleDiagnosticReport.maximumEvents)
                .map(CookleDiagnosticReport.supportEvent)
            let previous = Snapshot(sessionIdentifier: snapshot.sessionIdentifier, events: previousEvents)
            store.setCodable(previous, for: previousKey)
        }
    }
}
