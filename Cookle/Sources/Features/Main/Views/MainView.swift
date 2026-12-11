import MHPlatform
import SwiftUI

struct MainView: View {
    @Environment(\.scenePhase)
    private var scenePhase
    @Environment(RemoteConfigurationService.self)
    private var remoteConfigurationService
    @Environment(MainNavigationModel.self)
    private var navigationModel
    @Environment(MHAppRoutePipeline<CookleRoute>.self)
    private var routePipeline
    @Environment(CookleAppLogging.self)
    private var logging

    @State private var dismissedUpdateRevision: Int?

    var body: some View {
        @Bindable var navigationModel = navigationModel

        MainTabView(
            selection: $navigationModel.selectedTab,
            diarySelection: $navigationModel.selectedDiary,
            diaryRecipeSelection: $navigationModel.selectedDiaryRecipe,
            recipeSelection: $navigationModel.selectedRecipe,
            photoSelection: $navigationModel.selectedPhoto,
            searchSelection: $navigationModel.selectedSearchRecipe,
            tagBrowser: $navigationModel.selectedTagBrowser,
            categorySelection: $navigationModel.selectedCategory,
            categoryRecipeSelection: $navigationModel.selectedCategoryRecipe,
            ingredientSelection: $navigationModel.selectedIngredient,
            ingredientRecipeSelection: $navigationModel.selectedIngredientRecipe,
            incomingSearchQuery: $navigationModel.incomingSearchQuery
        )
        .sheet(isPresented: $navigationModel.isSettingsPresented, onDismiss: settingsDidDismiss) {
            SettingsNavigationView(
                incomingSelection: $navigationModel.incomingSettingsSelection
            )
            .recipeFormPresentationHost()
            .onAppear {
                logging.recordSettings(.appeared)
            }
            .task(id: scenePhase) {
                if scenePhase == .active {
                    await logging.measureSettingsResponsiveness()
                }
            }
        }
        // Keep unsaved recipe drafts above navigation containers so resizing
        // and destination changes preserve the active editor.
        .recipeFormPresentationHost()
        .alert(Text("Update Required"), isPresented: isUpdateRequiredBinding) {
            Button {
                guard let appStoreURL = URL(
                    string: "https://apps.apple.com/app/id6483363226"
                ) else {
                    return
                }
                UIApplication.shared.open(appStoreURL)
            } label: {
                Text("Open App Store")
            }
            Button("Cancel", role: .cancel) {
                dismissedUpdateRevision = remoteConfigurationService.updates.evaluation?.revision
            }
        } message: {
            Text("Update Cookle to continue making changes. You can still view and export your data.")
        }
        .onAppear {
            handleRouteParseFailureIfNeeded()
        }
        .onChange(of: routePipeline.lastParseFailureURL) {
            handleRouteParseFailureIfNeeded()
        }
    }
}

@MainActor
private extension MainView {
    var isUpdateRequiredBinding: Binding<Bool> {
        .init(
            get: {
                remoteConfigurationService.isUpdateRequired
                    && remoteConfigurationService.updates.evaluation?.revision != dismissedUpdateRevision
            },
            set: { isPresented in
                if isPresented == false {
                    dismissedUpdateRevision = remoteConfigurationService.updates.evaluation?.revision
                }
            }
        )
    }

    func settingsDidDismiss() {
        logging.recordSettings(.dismissed)
    }

    func handleRouteParseFailureIfNeeded() {
        guard let invalidURL = routePipeline.lastParseFailureURL else {
            return
        }

        let routeLogger = logging.logger(
            category: "RouteParseFailure",
            source: #fileID
        )
        routeLogger.warning(
            "deep-link route parse failed",
            metadata: [
                "url": invalidURL.absoluteString
            ]
        )
        routePipeline.clearLastParseFailure()
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    MainView()
}
