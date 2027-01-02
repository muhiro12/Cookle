import CookleLibrary
import FoundationModels

@available(iOS 26.0, macOS 26.0, *)
extension RecipeProcessingMethod {
    @available(iOS 27.0, macOS 27.0, *)
    private static let cloudModel = PrivateCloudComputeLanguageModel()

    var modelAvailability: RecipeProcessingAvailability.Status {
        switch self {
        case .onDevice:
            return SystemLanguageModel.default.availability == .available ? .available : .unavailable
        case .privateCloudCompute:
            guard #available(iOS 27.0, macOS 27.0, *) else {
                return .unsupported
            }
            guard Self.cloudModel.availability == .available else {
                return .unavailable
            }
            let quota = Self.cloudModel.quotaUsage
            if quota.isLimitReached {
                return .quotaReached
            }
            if case .belowLimit(let usage) = quota.status, usage.isApproachingLimit {
                return .quotaApproaching
            }
            return .available
        }
    }

    var isModelAvailable: Bool {
        let availability = modelAvailability
        return availability != .unsupported && availability != .unavailable
    }

    var unavailableReason: RecipeModelInferenceError? {
        modelAvailability.unavailableReason(for: self)
    }

    @available(iOS 27.0, macOS 27.0, *)
    private static func classifiedCloudError(_ error: any Error) -> any Error {
        if error is CancellationError || error is RecipeGenerationError || error is RecipeModelInferenceError {
            return error
        }
        if let cloudError = error as? PrivateCloudComputeLanguageModel.Error {
            switch cloudError {
            case .networkFailure:
                return RecipeGenerationError.networkFailure
            case .quotaLimitReached:
                return RecipeGenerationError.quotaLimitReached
            case .serviceUnavailable:
                return RecipeGenerationError.serviceUnavailable
            @unknown default:
                return RecipeGenerationError.requestFailed
            }
        }
        if let modelError = error as? LanguageModelError {
            if case .rateLimited = modelError {
                return RecipeGenerationError.rateLimited
            }
            return modelError
        }
        // Opaque framework errors can hide a rate limit, but private numeric
        // codes are not a stable contract for classifying the cause.
        return RecipeGenerationError.requestFailed
    }

    func session(instructions: String, history: [Transcript.Entry] = []) throws -> LanguageModelSession {
        let transcript = Transcript(entries: [
            .instructions(.init(segments: [.text(.init(content: instructions))], toolDefinitions: []))
        ] + history)
        switch self {
        case .onDevice:
            return .init(model: SystemLanguageModel.default, transcript: transcript)
        case .privateCloudCompute:
            if #available(iOS 27.0, macOS 27.0, *) {
                return .init(model: Self.cloudModel, transcript: transcript)
            }
            throw RecipeModelInferenceError.cloudUnavailable
        }
    }

    func inferenceError(_ error: any Error) -> RecipeModelInferenceError {
        if let inferenceError = error as? RecipeModelInferenceError {
            return inferenceError
        }
        if #available(iOS 27.0, macOS 27.0, *), self == .privateCloudCompute {
            return .init(error: Self.classifiedCloudError(error))
        }
        return .init(error: error)
    }
}

@available(iOS 26.0, macOS 26.0, *)
extension RecipeProcessingAvailability.Status {
    func unavailableReason(for method: RecipeProcessingMethod) -> RecipeModelInferenceError? {
        switch self {
        case .available, .quotaApproaching:
            nil
        case .unsupported, .unavailable:
            method == .onDevice ? .unavailable : .cloudUnavailable
        case .quotaReached:
            .cloudQuotaLimitReached
        }
    }
}
