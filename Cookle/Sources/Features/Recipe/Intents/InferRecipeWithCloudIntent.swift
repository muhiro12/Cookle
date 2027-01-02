import AppIntents

@available(iOS 27.0, macOS 27.0, *)
struct InferRecipeWithCloudIntent: AppIntent {
    static var title: LocalizedStringResource {
        .init("Infer Recipe with Private Cloud Compute")
    }

    @Parameter(title: "Recipe Text")
    private var text: String

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<InferredRecipeEntity> {
        let inferred = try await RecipeFoundationModelInferenceOperations.infer(
            text: text,
            method: .privateCloudCompute
        )
        return .result(value: InferredRecipeEntity(inferred))
    }
}
