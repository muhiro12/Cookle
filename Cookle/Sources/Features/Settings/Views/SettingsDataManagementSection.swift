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
            exportMenu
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
                    Export your records for use in other apps. \
                    Even without photos, the file includes the text of your recipes and diary entries.
                    """
                )
                Text(
                    """
                    When moving to another device, import the file soon after export. \
                    Future versions of Cookle may not support older file formats.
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
    var exportMenu: some View {
        Menu {
            Button("Cookle File with Photos") {
                requestedFormat = .package
            }
            Button("Cookle File without Photos") {
                requestedFormat = .packageWithoutPhotos
            }
            Button("JSON without Photos") {
                requestedFormat = .recordsJSON
            }
        } label: {
            Label("Export Data", systemImage: "tray.and.arrow.up")
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
    }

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
