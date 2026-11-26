import SwiftData
import SwiftUI

struct SettingsDataManagementSection: View {
    let model: SettingsScreenModel
    let modelContainer: ModelContainer
    let settingsActionService: SettingsActionService
    let isICloudEnabled: Bool
    @State private var requestedFormat: CookleDataArchiveDocument.Format?

    var body: some View {
        Section {
            Menu("Export Data", systemImage: "tray.and.arrow.up") {
                Button("Cookle File with Photos") {
                    requestedFormat = .package
                }
                Button("Cookle File without Photos") {
                    requestedFormat = .packageWithoutPhotos
                }
                Button("JSON without Photos") {
                    requestedFormat = .recordsJSON
                }
            }
            .disabled(isManageActionUnavailable)
            Button("Import Data", systemImage: "tray.and.arrow.down") {
                model.isDataImporterPresented = true
            }
            .disabled(isManageActionUnavailable)
            Button("Delete All", systemImage: "trash", role: .destructive) {
                model.isDeleteAllConfirmationPresented = true
            }
            .disabled(isManageActionUnavailable)
            if model.isManageActionInProgress {
                Label {
                    Text("Working...")
                } icon: {
                    ProgressView()
                }
            }
        } header: {
            Text("Manage")
        } footer: {
            VStack(alignment: .leading) {
                Text(
                    """
                    Export your recipes, diary entries, and photos for use in other apps. \
                    To transfer them to another device, import the file there soon after exporting.
                    """
                )
                if isICloudEnabled {
                    Text(
                        """
                        Export with photos before importing or deleting, because neither can be undone. \
                        Imports and Delete All sync to other devices using the same iCloud account.
                        """
                    )
                } else {
                    Text(
                        """
                        Export with photos before importing or deleting, because neither can be undone. \
                        Delete All permanently removes recipes, diaries, tags, and photos from this device.
                        """
                    )
                }
            }
        }
        .task(id: requestedFormat) {
            await prepareRequestedExport()
        }
        .onDisappear {
            requestedFormat = nil
        }
    }
}

private extension SettingsDataManagementSection {
    var isManageActionUnavailable: Bool {
        model.isManageActionInProgress || requestedFormat != nil
    }

    func prepareRequestedExport() async {
        guard let requestedFormat else {
            return
        }
        await model.prepareDataExport(
            modelContainer: modelContainer,
            settingsActionService: settingsActionService,
            format: requestedFormat
        )
        self.requestedFormat = nil
    }
}
