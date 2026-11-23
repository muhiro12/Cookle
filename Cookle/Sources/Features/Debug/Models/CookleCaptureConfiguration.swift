#if DEBUG
import Foundation

/// Launch-environment configuration for App Store screenshot capture runs.
///
/// Capture runs replace the live store with the app-owned localized sample data so
/// screenshots stay reproducible across locales and device families.
enum CookleCaptureConfiguration {
    private enum EnvironmentKey {
        static let photoDirectory = "COOKLE_CAPTURE_PHOTO_DIRECTORY"
        static let baseDate = "COOKLE_CAPTURE_BASE_DATE"
        static let screen = "COOKLE_CAPTURE_SCREEN"
        static let profile = "COOKLE_CAPTURE_PROFILE"
        static let emptyStore = "COOKLE_CAPTURE_EMPTY_STORE"
    }

    private enum EnabledValue {
        static let enabled = "1"
    }

    /// Indicates whether the current process runs with capture fixtures.
    static var isEnabled: Bool {
        CookleCaptureEnvironment.isEnabled
    }

    /// Enables real companion transport over the isolated capture store.
    static var usesWatchSync: Bool {
        isEnabled && CookleCaptureEnvironment.value(for: "COOKLE_CAPTURE_WATCH_SYNC") == EnabledValue.enabled
    }

    /// The isolated fixture dataset, including support for the original empty-store flag.
    static var profile: CookleSampleProfile {
        if CookleCaptureEnvironment.value(for: EnvironmentKey.emptyStore) == EnabledValue.enabled {
            return .empty
        }
        guard let rawValue = CookleCaptureEnvironment.value(for: EnvironmentKey.profile) else {
            return .ordinary
        }
        return CookleSampleProfile(rawValue: rawValue) ?? .ordinary
    }

    /// Lets an isolated capture run schedule real timer notifications and
    /// Live Activities for native verification. Off by default so captures
    /// never prompt for permission or leave system alerts behind.
    static var usesTimerDelivery: Bool {
        CookleCaptureEnvironment.usesTimerDelivery
    }

    /// Opts dedicated notification QA into native delivery over sample data only.
    static var usesSuggestionDelivery: Bool {
        CookleCaptureEnvironment.usesSuggestionDelivery
    }

    /// Directory holding the sample photo files named by `SamplePhotoAsset`.
    static var photoDirectoryURL: URL? {
        guard let photoDirectoryPath = CookleCaptureEnvironment.value(for: EnvironmentKey.photoDirectory) else {
            return nil
        }
        return .init(
            fileURLWithPath: photoDirectoryPath,
            isDirectory: true
        )
    }

    /// Fixed reference date that keeps visible sample dates deterministic.
    static var baseDate: Date {
        guard let baseDateValue = CookleCaptureEnvironment.value(for: EnvironmentKey.baseDate),
              let date = ISO8601DateFormatter().date(from: baseDateValue) else {
            return CookleSampleProfile.captureReferenceDate
        }
        return date
    }

    /// Screen the capture run opens, so every locale captures the same state.
    static var screen: CookleCaptureScreen {
        guard let screenValue = CookleCaptureEnvironment.value(for: EnvironmentKey.screen),
              let captureScreen = CookleCaptureScreen(rawValue: screenValue) else {
            return .diary
        }
        return captureScreen
    }

    /// Indicates whether the capture run opens the recipe edit form over the recipe detail.
    static var presentsRecipeForm: Bool {
        isEnabled && screen.presentsRecipeForm
    }

    /// Indicates whether the capture run opens the cooking session over the recipe detail.
    static var presentsCooking: Bool {
        isEnabled && screen.presentsCooking
    }
}
#endif
