import CryptoKit
import Foundation
import MCP

@MainActor
enum CookleMCPOutput {
    static func recipe(_ recipe: Recipe) -> MCP.Value {
        guard let entity = RecipeEntity(recipe) else {
            return .null
        }
        var fields: [String: MCP.Value] = [
            "id": .string(entity.id),
            "name": .string(entity.name),
            "servingSize": .int(entity.servingSize),
            "cookingTime": .int(entity.cookingTime),
            "ingredients": .array(entity.ingredients.map { ingredient in
                ["ingredient": .string(ingredient.ingredient), "amount": .string(ingredient.amount)]
            }),
            "steps": .array(entity.steps.map(MCP.Value.string)),
            "categories": .array(entity.categories.sorted().map(MCP.Value.string)),
            "note": .string(entity.note),
            "modifiedTimestamp": .string(entity.modifiedTimestamp.formatted(.iso8601))
        ]
        if let revision = revision(of: fields, recipe: recipe) {
            fields["revision"] = .string(revision)
        }
        return .object(fields)
    }

    // Comparison token for editable text and precise modification time, not an access credential.
    // Photos remain unchanged by the text-only update.
    private static func revision(of fields: [String: MCP.Value], recipe: Recipe) -> String? {
        var snapshot = fields
        snapshot["modifiedTimestamp"] = .string(String(recipe.modifiedTimestamp.timeIntervalSinceReferenceDate))
        guard let text = try? encode(.object(snapshot)) else {
            return nil
        }
        return Data(SHA256.hash(data: Data(text.utf8))).base64EncodedString()
    }

    static func diary(_ diary: Diary) -> MCP.Value {
        [
            "date": .string(CookleMCPInput.dateFormatter().string(from: diary.date)),
            "note": .string(diary.note),
            "meals": .array((diary.objects ?? []).sorted().map { row in
                [
                    "type": row.type.map { .string($0.id) } ?? .null,
                    "order": .int(row.order),
                    "recipe": row.recipe.map(recipe) ?? .null
                ]
            })
        ]
    }

    static func encode(_ value: MCP.Value) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        guard let text = try String(bytes: encoder.encode(value), encoding: .utf8) else {
            throw MCPError.internalError("Encoding failed.")
        }
        return text
    }
}
