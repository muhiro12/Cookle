import Foundation
import MHPlatformCore

enum CooklePreferenceDomains {
    static var standard: MHUserDefaultsSelection {
        #if DEBUG
        if let capture {
            return capture
        }
        #endif
        return .standard
    }

    static var shared: MHUserDefaultsSelection {
        #if DEBUG
        if let capture {
            return capture
        }
        #endif
        return .suite(UserDefaults.appGroupIdentifier)
    }

    static var suggestions: MHUserDefaultsSelection {
        #if DEBUG
        if CookleCaptureEnvironment.usesSuggestionDelivery {
            return .suite("Cookle.capture.suggestion")
        }
        #endif
        return standard
    }

    #if DEBUG
    private static let capture: MHUserDefaultsSelection? = {
        guard CookleCaptureEnvironment.isEnabled else {
            return nil
        }
        let suiteName = "Cookle.capture.preferences"
        let selection = MHUserDefaultsSelection.suite(suiteName)
        selection.resolveUserDefaults().removePersistentDomain(forName: suiteName)
        return selection
    }()
    #endif
}
