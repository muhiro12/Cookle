import CookleLibrary
import Testing

struct RecipeProcessingAvailabilityTests {
    @Test(arguments: [RecipeProcessingAvailability.Purpose.mealPlanning, .generation])
    func model_workflows_prefer_usable_cloud_and_allow_approaching_quota(
        purpose: RecipeProcessingAvailability.Purpose
    ) {
        let availability = RecipeProcessingAvailability(
            purpose: purpose,
            onDevice: .available,
            privateCloudCompute: .quotaApproaching
        )
        #expect(availability.recommendedMethod == .privateCloudCompute)
        #expect(availability.supportedMethods == [.onDevice, .privateCloudCompute])
        #expect(availability.canSelect(.privateCloudCompute, isLoading: false))
        #expect(availability.canSubmit("Dinner", method: .privateCloudCompute, isLoading: false))
    }

    @Test(arguments: [RecipeProcessingAvailability.Status.unavailable, .quotaReached])
    func unavailable_cloud_remains_visible_but_cannot_be_selected_or_used(
        status: RecipeProcessingAvailability.Status
    ) {
        let availability = RecipeProcessingAvailability(
            purpose: .mealPlanning,
            onDevice: .available,
            privateCloudCompute: status
        )
        #expect(availability.supportedMethods == [.onDevice, .privateCloudCompute])
        #expect(availability.status(for: .privateCloudCompute) == status)
        #expect(availability.recommendedMethod == .onDevice)
        #expect(!availability.canSelect(.privateCloudCompute, isLoading: false))
        #expect(!availability.canSubmit("Dinner", method: .privateCloudCompute, isLoading: false))
        #expect(availability.canSubmit("Dinner", method: .onDevice, isLoading: false))
    }

    @Test
    func unsupported_cloud_is_omitted_but_local_availability_is_preserved() {
        let availability = RecipeProcessingAvailability(
            purpose: .mealPlanning,
            onDevice: .available,
            privateCloudCompute: .unsupported
        )
        #expect(availability.supportedMethods == [.onDevice])
        #expect(availability.recommendedMethod == .onDevice)
        #expect(!availability.canSelect(.privateCloudCompute, isLoading: false))
    }

    @Test(arguments: [RecipeProcessingAvailability.Status.unavailable, .quotaReached])
    func neither_usable_method_yields_no_recommendation_or_submit(status: RecipeProcessingAvailability.Status) {
        let availability = RecipeProcessingAvailability(
            purpose: .mealPlanning,
            onDevice: .unavailable,
            privateCloudCompute: status
        )
        #expect(availability.supportedMethods == [.onDevice, .privateCloudCompute])
        #expect(availability.recommendedMethod == nil)
        #expect(!availability.canSubmit("Dinner", method: nil, isLoading: false))
        #expect(!availability.canSelect(.onDevice, isLoading: false))
        #expect(!availability.canSelect(.privateCloudCompute, isLoading: false))
    }

    @Test
    func extraction_keeps_intentional_local_fallback_without_model_availability() {
        let extraction = RecipeProcessingAvailability(
            purpose: .extraction,
            onDevice: .unavailable,
            privateCloudCompute: .available
        )
        let generation = RecipeProcessingAvailability(
            purpose: .generation,
            onDevice: .unavailable,
            privateCloudCompute: .available
        )
        #expect(extraction.recommendedMethod == .onDevice)
        #expect(extraction.canSubmit("Name: Soup", method: .onDevice, isLoading: false))
        #expect(generation.recommendedMethod == .privateCloudCompute)
        #expect(!generation.canSelect(.onDevice, isLoading: false))
        #expect(!generation.canSubmit("Soup", method: .onDevice, isLoading: false))
    }

    @Test
    func an_availability_change_disables_and_reenables_the_selected_destination_without_switching_it() {
        let selected = RecipeProcessingMethod.privateCloudCompute
        let message = "12／5までの卵が2つ残っています。3人分の夕食を作りたいです。"
        let before = RecipeProcessingAvailability(
            purpose: .mealPlanning,
            onDevice: .available,
            privateCloudCompute: .available
        )
        let after = RecipeProcessingAvailability(
            purpose: .mealPlanning,
            onDevice: .available,
            privateCloudCompute: .quotaReached
        )
        #expect(before.canSubmit(message, method: selected, isLoading: false))
        #expect(!after.canSubmit(message, method: selected, isLoading: false))
        #expect(after.recommendedMethod == .onDevice)
        #expect(after.canSelect(.onDevice, isLoading: false))
        #expect(before.canSubmit(message, method: selected, isLoading: false))
    }

    @Test(arguments: ["Dinner", "12／5までの卵が2つ残っています。", "Paste:\n3人分の夕食"])
    func nonempty_committed_text_can_submit_only_when_idle(text: String) {
        let availability = RecipeProcessingAvailability(
            purpose: .mealPlanning,
            onDevice: .available,
            privateCloudCompute: .available
        )
        #expect(availability.canSubmit(text, method: .onDevice, isLoading: false))
        #expect(!availability.canSubmit(text, method: .onDevice, isLoading: true))
        #expect(!availability.canSelect(.privateCloudCompute, isLoading: true))
        #expect(!availability.canSubmit(text, method: nil, isLoading: false))
    }

    @Test(arguments: ["", " ", "\n\t", "　"])
    func whitespace_does_not_enable_submission(text: String) {
        let availability = RecipeProcessingAvailability(
            purpose: .mealPlanning,
            onDevice: .available,
            privateCloudCompute: .available
        )
        #expect(!availability.canSubmit(text, method: .onDevice, isLoading: false))
    }
}
