import SwiftUI

struct CookleDiagnosticsView: View {
    @Environment(CookleAppLogging.self)
    private var logging

    @State private var report: CookleDiagnosticReport?

    var body: some View {
        List {
            Section {
                Toggle("Diagnostic Mode", isOn: .init(
                    get: { logging.bootstrap.isDiagnosticModeEnabled },
                    set: { logging.setDiagnosticModeEnabled($0) }
                ))
            } footer: {
                Text(
                    "Enable detailed logs before repeating a problem. Basic logs are always saved on this device."
                )
            }
            if let report {
                Section {
                    ShareLink(item: report, preview: SharePreview(Text(verbatim: "Cookle-Diagnostics.txt"))) {
                        Label("Share Diagnostics", systemImage: "square.and.arrow.up")
                    }
                } footer: {
                    Text("Review the report below before sharing it with support.")
                }
                Section {
                    Text(verbatim: report.text)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                }
            } else {
                ProgressView()
            }
        }
        .navigationTitle("Diagnostics")
        .task { await refresh() }
        .refreshable { await refresh() }
    }

    private func refresh() async {
        report = await CookleDiagnosticReport(logging: logging)
    }
}
