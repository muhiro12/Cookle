#if DEBUG
import Foundation

enum WatchCaptureConfiguration {
    static var isEnabled: Bool {
        CookleCaptureEnvironment.isEnabled
    }

    static var recipe: RecentRecipe? {
        let profile = CookleCaptureEnvironment.value(for: "COOKLE_CAPTURE_PROFILE")
            .flatMap(CookleSampleProfile.init(rawValue:)) ?? .ordinary
        return profile.watchRecipe()
    }
}
#endif
