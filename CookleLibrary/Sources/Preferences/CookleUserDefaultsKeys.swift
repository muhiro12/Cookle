import Foundation

/// Central catalog of app-owned `UserDefaults` storage keys.
public enum CookleUserDefaultsKeys {
    /// Keys stored in the standard app domain.
    public enum Standard: String, CaseIterable, Sendable {
        case announcementNotifications = "R3aK8nTx"
        case pendingAnnouncementReminder = "W2hM8sR4"
        case notifiedAnnouncementIDs = "U5xP2bQm"
        case readAnnouncementIDs = "C7uF3mQa"
        case isSubscribeOn = "qWeRty12"
        case usesSimpleAppearance = "p7Jm3Vx8"
        case isICloudOn = "AO9Yo1cC"
        case isDailyRecipeSuggestionNotificationOn = "m9Pq2Ls4"
        case lastEnabledRecipeSuggestionMode = "s8Kp6Dn3"
        case recipeSuggestionNotificationMode = "d4Hw9Cs6"
        case adaptiveRecipeSuggestionState = "b8Nm4Qp2"
        case dailyRecipeSuggestionHour = "r5Vn8Kt1"
        case dailyRecipeSuggestionMinute = "u7Bx3Jd6"
        case tipExperienceVersion = "t7Px9Nb4"
        case lastLaunchedAppVersion = "s9Kp4Ld2"
        case diaryFormSnapshot = "W6yH1nRu"
        case recipeFormSnapshot = "E8kP5sZa"
        case recentRecipeCatalog = "K7wT4cRb"
        case preferenceMigrationState = "N3dR7vXc"
        case detachedObjectCleanupCompleted = "G6rK4mTp"
        case currentLogSnapshot = "J4mK7pXd"
        case previousLogSnapshot = "Q9tB3cLf"
        case recipeBrowseSortSelection = "V4sP8nQm"
        case isRecipeGenerationOnDeviceOnly = "f6Qn2Rc9"
    }

    /// Keys stored in the shared app-group suite.
    public enum AppGroup: String, CaseIterable, Sendable {
        case pendingIntentDeepLinkURL = "L2nV8qRs"
    }

    /// All app-owned storage keys across the standard and shared domains.
    public static var allStorageKeys: [String] {
        Standard.allCases.map(\.rawValue)
            + AppGroup.allCases.map(\.rawValue)
    }
}
