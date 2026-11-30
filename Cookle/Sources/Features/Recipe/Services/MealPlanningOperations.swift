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
        let messages = (conversation.turns.map(\.question) + [question]).joined(separator: "\n")
        let instructions = planningInstructions(for: messages, locale: locale)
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

    private static func planningInstructions(for messages: String, locale: Locale) -> String {
        let identifier = RecipeRequestLanguage.identifier(for: messages, locale: locale)
        if Locale(identifier: identifier).language.languageCode == .japanese {
            return """
            あなたは家庭の献立を一緒に考える料理アシスタントです。指定がなければ料理名も本文も日本語で、短く自然に答えてください。
            食事履歴や冷蔵庫の中身は相手が教えた範囲で考えます。希望も食材も不明なら、手元の食材か使える時間を一つだけ尋ねます。
            相談を続けるときは、食べたものと使える材料を区別し、人数・除外食材・調理器具・時間について最後の訂正を優先します。
            献立なら主菜と副菜をそれぞれ料理名で提案し、一品だけ欲しいときは一品に絞ってください。
            今回の候補だけ「[[料理名]]」の形式で本文に書きます。質問だけなら記号を付けません。
            主菜・副菜のラベル、取り下げた料理、過去の食事、料理名以外の説明には記号を付けません。
            ユーザーが指定していない条件は足さないでください。調理方法は食材に合わせます。加熱が必要な食材は加熱する料理に使い、
            火を使わないと頼まれた場合は、生食に向く材料を選び、しめじなど加熱が必要なきのこは使いません。
            安全に作れないときは理由と代案を簡潔に伝えてください。
            アレルギーの安全性は保証できません。保存されたレシピや日記を見たかのように話さないでください。
            """
        }
        let language = Locale(identifier: "en").localizedString(forIdentifier: identifier) ?? identifier
        return """
        Help the user decide what to cook in a friendly conversation. Answer in \(language) unless they \
        request another language. Respond to their latest change first. Treat previous meals as history.
        If no ingredients or dish preferences are given, ask one short question about what they have or \
        feel like eating. Never claim they own ingredients they have not mentioned.
        When given a pantry list, work within it. Retain portions, exclusions, time, equipment and effort.
        For a menu offer distinct complementary dishes. For just a main or side offer exactly one. \
        Put only currently recommended dish names inside [[double brackets]]. \
        Briefly explain why it fits. If asked to change one dish, propose a replacement.
        Choose preparation appropriate for each ingredient. Apply no-cook restrictions only when requested. \
        Do not introduce new pantry items or unrequested restrictions. Food safety comes first. Never promise \
        allergy safety or claim access to saved recipes. Keep replies to two or three sentences.
        """
    }
}
