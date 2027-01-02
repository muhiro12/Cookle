import MHPlatform
import SwiftData
import SwiftUI

struct SettingsNavigationView: View {
    @Environment(\.cookleHorizontalSizeClass)
    private var horizontalSizeClass

    @Environment(CookleAppLogging.self)
    private var logging
    @Environment(MHAppRuntime.self)
    private var appRuntime
    @Environment(\.modelContext)
    private var context
    @Environment(SettingsActionService.self)
    private var settingsActionService

    @Binding private var incomingSelection: SettingsContent?

    /// Owned above the split layout so a pending import review survives size-class changes.
    @State private var model = SettingsScreenModel()

    @State private var hasPreparedCaptureImport = false

    @State private var selection: SettingsContent?
    @State private var columnVisibility = NavigationSplitViewVisibility.all
    @State private var preferredCompactColumn = NavigationSplitViewColumn.sidebar
    @State private var hasAppliedInitialCompactColumn = false

    var body: some View {
        NavigationSplitView(
            columnVisibility: $columnVisibility,
            preferredCompactColumn: $preferredCompactColumn
        ) {
            SettingsSidebarView(
                model: model,
                selection: sidebarSelection
            )
            .cookleSplitSidebar(isExpanded: horizontalSizeClass == .regular)
        } detail: {
            detailView(for: selection)
        }
        .onAppear {
            logging.recordSettings(.appeared, horizontalSizeClass: horizontalSizeClass)
        }
        .task {
            applyInitialCompactColumnIfNeeded()
            applyIncomingSelectionIfNeeded()
            #if DEBUG
            if hasPreparedCaptureImport == false {
                hasPreparedCaptureImport = true
                await model.prepareCaptureImportIfNeeded(context: context)
            }
            #endif
        }
        .onChange(of: incomingSelection) {
            applyIncomingSelectionIfNeeded()
        }
        .onChange(of: selection) {
            if selection == nil {
                columnVisibility = SplitColumnVisibilityPolicy.revealSidebar(
                    from: columnVisibility,
                    isThreeColumn: false
                )
            }
            if !completeSubscriptionIfNeeded() {
                syncPreferredCompactColumn()
            }
        }
        .onChange(of: appRuntime.premiumStatus) {
            completeSubscriptionIfNeeded()
        }
        .alert(
            Text("Cannot Complete Settings Action"),
            isPresented: isErrorPresentedBinding
        ) {
            Button("OK", role: .cancel) {
                model.errorMessage = nil
            }
        } message: {
            Text(model.errorMessage ?? "")
        }
        .dataImport(
            model: model,
            modelContainer: context.container,
            settingsActionService: settingsActionService,
            isICloudEnabled: context.container.isICloudSyncEnabled
        )
    }

    init(
        incomingSelection: Binding<SettingsContent?> = .constant(nil)
    ) {
        _incomingSelection = incomingSelection
    }
}

private extension SettingsNavigationView {
    var isErrorPresentedBinding: Binding<Bool> {
        .init(
            get: {
                model.errorMessage != nil
            },
            set: { isPresented in
                if isPresented == false {
                    model.errorMessage = nil
                }
            }
        )
    }

    var revealSettingsList: (() -> Void)? {
        guard horizontalSizeClass == .regular, columnVisibility == .detailOnly else {
            return nil
        }
        return { columnVisibility = .all }
    }

    var sidebarSelection: Binding<SettingsContent?> {
        .init(
            get: {
                if case .announcement = selection {
                    return .announcements
                }
                return selection
            },
            set: { content in
                selection = content
                // Re-selecting Advanced after Back must navigate even if its value is unchanged.
                syncPreferredCompactColumn()
            }
        )
    }

    func applyInitialCompactColumnIfNeeded() {
        guard !hasAppliedInitialCompactColumn else {
            return
        }

        hasAppliedInitialCompactColumn = true
        syncPreferredCompactColumn()
    }

    @ViewBuilder
    func detailView(for selection: SettingsContent?) -> some View {
        switch selection {
        case let .announcement(id):
            RemoteAnnouncementsView(selectedID: id)
        case .announcements:
            RemoteAnnouncementsView()
        case .notifications:
            SettingsNotificationsView(model: model)
        case .subscription:
            StoreListView()
        case .advanced:
            SettingsAdvancedView()
        case .license:
            LicenseView()
        #if os(macOS)
        case .mcp:
            CookleMCPSettingsView()
        #endif
        case .none:
            if appRuntime.premiumStatus == .active {
                SplitContentPlaceholder(
                    "Subscription Active",
                    systemImage: "checkmark.circle",
                    message: "You can manage iCloud sync in Settings.",
                    revealList: revealSettingsList
                )
            } else {
                SplitContentPlaceholder(
                    "Nothing Selected",
                    revealList: revealSettingsList
                )
            }
        }
    }

    func applyIncomingSelectionIfNeeded() {
        guard let incomingSelection else {
            return
        }

        self.incomingSelection = nil
        if incomingSelection == .subscription, appRuntime.premiumStatus == .active {
            return
        }

        selection = incomingSelection
        syncPreferredCompactColumn()
    }

    @discardableResult
    func completeSubscriptionIfNeeded() -> Bool {
        guard selection == .subscription, appRuntime.premiumStatus == .active else {
            return false
        }

        selection = nil
        columnVisibility = .all
        syncPreferredCompactColumn()
        return true
    }

    func syncPreferredCompactColumn() {
        preferredCompactColumn = CompactSplitColumnPolicy.twoColumn(
            hasDetailSelection: selection != nil
        )
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    SettingsNavigationView()
}
