import MHPlatform
import MHUI
import SwiftData
import SwiftUI

struct DiaryListView: View {
    @Environment(\.horizontalSizeClass)
    private var horizontalSizeClass

    @Environment(\.cookleSplitSidebarBackground)
    private var sidebarBackground

    @Environment(\.scenePhase)
    private var scenePhase
    @Environment(\.isPresented)
    private var isPresented
    @Environment(MainNavigationModel.self)
    private var navigationModel
    @Environment(\.mhTheme)
    private var theme

    @Query(.diaries(.all))
    private var diaries: [Diary]
    @Query(sort: [SortDescriptor(\Recipe.modifiedTimestamp, order: .reverse), SortDescriptor(\Recipe.name)])
    private var recipes: [Recipe]

    private let usesSidebarToolbar: Bool

    @Binding private var diary: Diary?
    @State private var showsDiagnostics = false
    @State private var currentDate = Self.displayDate

    var body: some View {
        Group {
            if diaries.isEmpty, recipes.isEmpty {
                ContentUnavailableView {
                    Label("No Diaries Yet", systemImage: "book.closed")
                } description: {
                    Text("A dish name or a few words is enough to start.")
                } actions: {
                    DiaryMealPlanningButton()
                    AddDiaryButton()
                    AddRecipeButton()
                }
                .cookleEmptyState()
            } else {
                diaryContent
            }
        }
        .onAppear {
            currentDate = Self.displayDate
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                currentDate = Self.displayDate
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            currentDate = Self.displayDate
        }
        .cookleTopLevelNavigationChrome("Diaries")
        .sheet(isPresented: $showsDiagnostics) {
            NavigationStack {
                CookleDiagnosticsView()
                    .toolbar { CloseButton() }
            }
        }
        .toolbar {
            if !isPresented {
                diagnosticsToolbarItem
                ToolbarItem(placement: .topBarLeading) {
                    ActiveAnnouncements { _, unreadCount in
                        Button("Settings", systemImage: settingsSymbol(unreadCount: unreadCount)) {
                            navigationModel.isSettingsPresented = true
                        }
                        .badge(unreadCount)
                        .accessibilityHint(Text("Unread announcements: \(unreadCount)"), isEnabled: unreadCount > 0)
                    }
                }
            }
            if !diaries.isEmpty || !recipes.isEmpty {
                ToolbarItem(placement: usesSidebarToolbar ? .secondaryAction : .primaryAction) {
                    AddRecipeButton()
                }
                if #available(iOS 26.0, *), !usesSidebarToolbar {
                    ToolbarSpacer(.fixed, placement: .primaryAction)
                }
                ToolbarItem(placement: .primaryAction) {
                    AddDiaryButton()
                }
            }
            if isPresented {
                ToolbarItem(placement: .cancellationAction) {
                    CloseButton()
                }
            }
        }
    }

    init(selection: Binding<Diary?> = .constant(nil), usesSidebarToolbar: Bool = false) {
        _diary = selection
        self.usesSidebarToolbar = usesSidebarToolbar
    }
}

private extension DiaryListView {
    static var displayDate: Date {
        #if DEBUG
        if CookleCaptureConfiguration.isEnabled {
            return CookleCaptureConfiguration.baseDate
        }
        #endif
        return .now
    }

    var diagnosticsToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .secondaryAction) {
            Button("Diagnostics", systemImage: "stethoscope") {
                showsDiagnostics = true
            }
        }
    }

    var diaryContent: some View {
        VStack(spacing: theme.spacing.section) {
            DuplicateDiaryRepairSection()
            DiaryTodaySection(
                diaries: todayDiaries(on: currentDate),
                date: currentDate,
                selection: $diary
            )
            DiaryRecipeInspirationSection(recipes: recipes) { recipe in
                navigationModel.selectedRecipe = recipe
                navigationModel.selectedTab = .recipe
            }
            historySections(on: currentDate)
        }
        .mhScreen(background: sidebarBackground)
    }

    func settingsSymbol(unreadCount: Int) -> String {
        if #available(iOS 26, *) {
            return "gear"
        }
        return unreadCount > 0 ? "gear.badge" : "gear"
    }

    func todayDiaries(on date: Date) -> [Diary] {
        diaries.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    @ViewBuilder
    func historySections(on date: Date) -> some View {
        let history = diaries.filter { !Calendar.current.isDate($0.date, inSameDayAs: date) }
        let groups = Dictionary(grouping: history) { $0.date.formatted(.dateTime.year().month()) }
            .sorted { $0.value[0].date > $1.value[0].date }
        ForEach(groups, id: \.key) { group in
            MHGroupedRows {
                diaryRows(group.value)
            }
            .mhSection(title: Text(group.key))
            AdvertisementSection(.compact)
        }
    }

    func diaryRows(_ rows: [Diary]) -> some View {
        ForEach(rows) { row in
            Button {
                $diary.cookleSelectForNavigation(row)
            } label: {
                HStack {
                    DiaryLabel()
                        .environment(row)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if horizontalSizeClass != .regular {
                        Image(systemName: "chevron.forward")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                }
                .cookleButtonRowContent()
            }
            .buttonStyle(.plain)
            .diaryRowContextMenu(for: row)
        }
    }
}

#if DEBUG
#Preview("Diary landing") {
    NavigationStack {
        DiaryListView()
    }
    .cooklePreviewAppAssembly(DiaryRecipeSelectionPreview.assembly)
}
#Preview("Diary landing in app navigation") {
    MainView()
        .cooklePreviewAppAssembly(DiaryRecipeSelectionPreview.assembly)
}
#endif
