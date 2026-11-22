#if DEBUG
import Foundation

/// Launch-environment configuration for App Store screenshot capture runs on Apple Watch.
///
/// Capture runs replace the companion connection with a fixed cooking session snapshot
/// so screenshots stay reproducible across locales.
enum WatchCaptureConfiguration {
    private enum EnvironmentKey {
        static let isEnabled = "COOKLE_CAPTURE_MODE"
        static let screen = "COOKLE_CAPTURE_SCREEN"
        static let profile = "COOKLE_CAPTURE_PROFILE"
        static let baseDate = "COOKLE_CAPTURE_BASE_DATE"
        static let snapshot = "COOKLE_CAPTURE_SNAPSHOT"
    }

    private enum EnabledValue {
        static let enabled = "1"
    }

    /// Indicates whether the current process runs with capture fixtures.
    static var isEnabled: Bool {
        environmentValue(for: EnvironmentKey.isEnabled) == EnabledValue.enabled
    }

    /// Screen the capture run opens, so every locale captures the same state.
    static var screen: WatchCaptureScreen {
        guard let screenValue = environmentValue(for: EnvironmentKey.screen),
              let captureScreen = WatchCaptureScreen(rawValue: screenValue) else {
            return .cookingStep
        }
        return captureScreen
    }

    /// Uses a supplied companion payload or starts the shared fixture recipe.
    static var snapshot: CookingSessionSnapshot? {
        guard !screen.showsInactiveSession else {
            return nil
        }
        let profile = environmentValue(for: EnvironmentKey.profile)
            .flatMap(CookleSampleProfile.init(rawValue:)) ?? .ordinary
        guard profile != .empty else {
            return nil
        }
        if let encodedSnapshot = environmentValue(for: EnvironmentKey.snapshot) {
            return CookingSessionSnapshot.decoded(from: encodedSnapshot)
        }
        let baseDate = environmentValue(for: EnvironmentKey.baseDate).flatMap { date in
            ISO8601DateFormatter().date(from: date)
        } ?? CookleSampleProfile.captureReferenceDate
        return profile.cookingSnapshot(startedAt: baseDate)
    }

    private static func environmentValue(for key: String) -> String? {
        guard let value = ProcessInfo.processInfo.environment[key],
              !value.isEmpty else {
            return nil
        }
        return value
    }
}
#endif
