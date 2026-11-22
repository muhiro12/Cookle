/// The method used to generate an unsaved recipe draft.
public typealias RecipeGenerationStatus = RecipeProcessingMethod

/// The selected execution destination for a recipe request.
public enum RecipeProcessingMethod: Hashable, Sendable {
    /// Process the input locally on the current device.
    case onDevice
    /// Send the input to Apple's Private Cloud Compute model.
    case privateCloudCompute
}
