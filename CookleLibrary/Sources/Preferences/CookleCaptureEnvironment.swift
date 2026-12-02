#if DEBUG
import Foundation

/// Launch values shared by capture consumers and preference routing.
public enum CookleCaptureEnvironment {
    /// Enables the isolated capture environment for this process.
    public static let isEnabled = value(for: "COOKLE_CAPTURE_MODE") == "1"

    /// Allows suggestion delivery and preserves the state used by cold-launch QA.
    public static let usesSuggestionDelivery = isEnabled
        && value(for: "COOKLE_CAPTURE_SUGGESTION_DELIVERY") == "1"

    /// Allows the capture run to schedule and receive real timer notifications.
    public static let usesTimerDelivery = isEnabled && value(for: "COOKLE_CAPTURE_TIMER_DELIVERY") == "1"

    /// Retains the opt-in for a QA build when launched by the system.
    public static func value(for key: String) -> String? {
        let configured = ProcessInfo.processInfo.environment[key]
            ?? Bundle.main.object(forInfoDictionaryKey: key) as? String
        guard let configured, !configured.isEmpty else {
            return nil
        }
        return configured
    }
}
#endif
