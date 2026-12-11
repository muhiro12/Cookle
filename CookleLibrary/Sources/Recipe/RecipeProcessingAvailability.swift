import Foundation

/// The methods currently usable for a recipe workflow, independent of how the model reports its state.
public struct RecipeProcessingAvailability: Sendable {
    public enum Purpose: Sendable {
        case extraction
        case generation
        case mealPlanning
    }

    public enum Status: Sendable {
        case unsupported
        case unavailable
        case quotaReached
        case quotaApproaching
        case available

        public var isUsable: Bool {
            self == .available || self == .quotaApproaching
        }
    }

    public let purpose: Purpose
    public let onDevice: Status
    public let privateCloudCompute: Status

    public var supportedMethods: [RecipeProcessingMethod] {
        [RecipeProcessingMethod.onDevice, .privateCloudCompute].filter { method in
            status(for: method) != .unsupported
        }
    }

    public var recommendedMethod: RecipeProcessingMethod? {
        let preferred: RecipeProcessingMethod = purpose == .extraction ? .onDevice : .privateCloudCompute
        let alternative: RecipeProcessingMethod = preferred == .onDevice ? .privateCloudCompute : .onDevice
        if isUsable(preferred) {
            return preferred
        }
        if isUsable(alternative) {
            return alternative
        }
        return nil
    }

    public init(purpose: Purpose, onDevice: Status, privateCloudCompute: Status) {
        self.purpose = purpose
        self.onDevice = onDevice
        self.privateCloudCompute = privateCloudCompute
    }

    public func status(for method: RecipeProcessingMethod) -> Status {
        switch method {
        case .onDevice:
            // Source-grounded extraction has an intentional deterministic fallback.
            if purpose == .extraction, onDevice != .unsupported {
                return .available
            }
            return onDevice
        case .privateCloudCompute:
            return privateCloudCompute
        }
    }

    public func isUsable(_ method: RecipeProcessingMethod?) -> Bool {
        guard let method else {
            return false
        }
        return status(for: method).isUsable
    }

    public func canSelect(_ method: RecipeProcessingMethod?, isLoading: Bool) -> Bool {
        !isLoading && isUsable(method)
    }

    public func canSubmit(_ text: String, method: RecipeProcessingMethod?, isLoading: Bool) -> Bool {
        canSelect(method, isLoading: isLoading)
            && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
