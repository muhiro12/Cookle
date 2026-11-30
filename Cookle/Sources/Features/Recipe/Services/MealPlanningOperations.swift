import CookleLibrary
import Foundation
import FoundationModels

@available(iOS 26.0, *)
enum MealPlanningOperations {
    static func response(
        to question: String,
        in conversation: MealPlanningConversation,
        method: RecipeProcessingMethod,
        locale: Locale = .current
    ) async throws -> String {
        try Task.checkCancellation()
        if let reason = method.unavailableReason {
            throw reason
        }

        // Exclude failed or cancelled attempts when retrying or explicitly switching models.
        var history = [Transcript.Entry]()
        for turn in conversation.turns {
            history.append(.prompt(.init(segments: [.text(.init(content: turn.question))])))
            history.append(.response(.init(assetIDs: [], segments: [.text(.init(content: turn.reply))])))
        }
        let language = RecipeRequestLanguage.name(
            for: conversation.turns.map(\.question).joined(separator: "\n") + "\n" + question,
            locale: locale
        )
        let instructions = """
        Help the user decide what to cook in a friendly conversation. Answer in \(language) unless they \
        request another language. Respond to their latest change first. Treat previous meals as history.
        If no ingredients or dish preferences are given, ask one short question about what they have or \
        feel like eating. Never claim they own ingredients they have not mentioned.
        When given a pantry list, work within it. Retain portions, exclusions, time, equipment and effort.
        For a menu offer distinct complementary dishes. For just a main or side offer exactly one. \
        Mark only the name of each recommended dish in bold, like **Cucumber salad**. \
        Briefly explain why it fits. If asked to change one dish, propose a replacement.
        For no-cook requests use foods suitable to eat as supplied. Mushrooms that require cooking are \
        unsuitable; raw vegetables can be shredded for a slaw. Food safety comes first. Never promise \
        allergy safety or claim access to saved recipes. Keep replies to two or three sentences.
        """
        do {
            let session = try method.session(instructions: instructions, history: history)
            let reply = try await session.respond(to: question).content.trimmingCharacters(in: .whitespacesAndNewlines)
            try Task.checkCancellation()
            guard !reply.isEmpty else {
                throw RecipeModelInferenceError.retry
            }
            return reply
        } catch {
            try Task.checkCancellation()
            throw method.inferenceError(error)
        }
    }
}
