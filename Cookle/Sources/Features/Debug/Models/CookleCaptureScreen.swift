#if DEBUG
import Foundation

/// Screens reachable by a capture run without simulated user interaction.
enum CookleCaptureScreen: String {
    case diary
    case diaryDetail
    case diaryDetailWithRecipe
    case recipe
    case recipeDetail
    case recipeForm
    case cooking
    case photo
    case search
    case dataImport

    /// Indicates whether the capture run opens the recipe edit form over the recipe detail.
    var presentsRecipeForm: Bool {
        self == .recipeForm
    }

    /// Indicates whether the capture run opens the cooking session over the recipe detail.
    var presentsCooking: Bool {
        self == .cooking
    }

    /// Opens the same lunch recipe the diary lists, so the detail column is not a duplicate.
    private static func firstLunchRecipe(
        in diary: Diary?
    ) -> Recipe? {
        diary?.objects?
            .sorted { $0.order < $1.order }
            .first { $0.type == .lunch }?
            .recipe
    }

    @MainActor
    func apply(
        to navigationModel: MainNavigationModel,
        cookingSessionStore: CookingSessionStore,
        primaryRecipe: Recipe?,
        diaries: [Diary],
        baseDate: Date
    ) {
        switch self {
        case .diary:
            navigationModel.selectedTab = .diary
        case .diaryDetail:
            navigationModel.selectedTab = .diary
            navigationModel.selectedDiary = diaries.first
        case .diaryDetailWithRecipe:
            navigationModel.selectedTab = .diary
            navigationModel.selectedDiary = diaries.first
            navigationModel.selectedDiaryRecipe = Self.firstLunchRecipe(
                in: diaries.first
            ) ?? primaryRecipe
        case .recipe:
            navigationModel.selectedTab = .recipe
        case .recipeDetail,
             .recipeForm:
            navigationModel.selectedTab = .recipe
            navigationModel.selectedRecipe = primaryRecipe
        case .cooking:
            navigationModel.selectedTab = .recipe
            navigationModel.selectedRecipe = primaryRecipe
            // The cooking screen is presented over the recipe detail, so the
            // session has to exist before the view appears.
            if let primaryRecipe {
                cookingSessionStore.startSession(for: primaryRecipe, startedAt: baseDate)
            }
        case .dataImport:
            navigationModel.isSettingsPresented = true
        case .photo:
            navigationModel.selectedTab = .photo
        case .search:
            navigationModel.selectedTab = .search
        }
    }
}
#endif
