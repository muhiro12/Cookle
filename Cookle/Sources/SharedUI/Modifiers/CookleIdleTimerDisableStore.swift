#if os(iOS)
import UIKit
#elseif os(macOS)
import IOKit.pwr_mgt
#endif

@MainActor
enum CookleIdleTimerDisableStore {
    private static let minimumRequestCount = 0
    private static let requestStep = 1

    private static var requestCount = minimumRequestCount

    #if os(macOS)
    private static var assertion: IOPMAssertionID?
    #endif

    static func acquire() {
        requestCount += requestStep
        applyCurrentState()
    }

    static func release() {
        requestCount = max(
            requestCount - requestStep,
            minimumRequestCount
        )
        applyCurrentState()
    }

    private static func applyCurrentState() {
        #if os(iOS)
        UIApplication.shared.isIdleTimerDisabled = requestCount > minimumRequestCount
        #elseif os(macOS)
        if requestCount > minimumRequestCount {
            guard assertion == nil else {
                return
            }
            var identifier = IOPMAssertionID(kIOPMNullAssertionID)
            let result = IOPMAssertionCreateWithName(
                kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "Cookle recipe reading" as CFString,
                &identifier
            )
            if result == kIOReturnSuccess {
                assertion = identifier
            }
        } else if let identifier = assertion {
            if IOPMAssertionRelease(identifier) == kIOReturnSuccess {
                assertion = nil
            }
        }
        #endif
    }
}
