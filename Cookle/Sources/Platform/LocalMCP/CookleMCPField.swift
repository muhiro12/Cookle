import MCP

struct CookleMCPField {
    static let breakfasts = recipeIDs("breakfasts")
    static let lunches = recipeIDs("lunches")
    static let dinners = recipeIDs("dinners")
    static let recipe = string("recipe", "Exact recipe ID returned by a recipe query")
    static let revision = string("revision", "Revision returned with this recipe. Read it again if it changed.")
    static let searchText = string("searchText")
    static let date = string("date", "Local calendar day, YYYY-MM-DD")
    static let name = string("name")
    static let servingSize = integer("servingSize")
    static let cookingTime = integer("cookingTime")
    static let ingredientsText = string("ingredientsText", "One ingredient and amount per line, separated by a colon")
    static let stepsText = string("stepsText", "One step per line")
    static let categoriesText = string("categoriesText", "One category per line")
    static let note = string("note")
    static let type = Self(
        name: "type",
        schema: ["type": "string", "enum": ["breakfast", "lunch", "dinner"]],
        required: true
    )

    let name: String
    let schema: [String: MCP.Value]
    let required: Bool

    static func string(_ name: String, _ description: String? = nil) -> Self {
        var properties: [String: MCP.Value] = ["type": "string"]
        properties["description"] = description.map(MCP.Value.string)
        return .init(name: name, schema: properties, required: true)
    }

    static func integer(_ name: String) -> Self {
        .init(name: name, schema: ["type": "integer", "minimum": 0], required: true)
    }

    static func recipeIDs(_ name: String) -> Self {
        .init(
            name: name,
            schema: ["type": "array", "items": ["type": "string"], "uniqueItems": true],
            required: true
        )
    }

    func accepts(_ value: MCP.Value) -> Bool {
        switch (schema["type"]?.stringValue, value) {
        case ("string", .string):
            schema["enum"]?.arrayValue?.contains(value) ?? true
        case ("integer", .int(let number)):
            number >= 0
        case ("array", .array(let values)):
            values.allSatisfy { $0.stringValue != nil }
                && Set(values.compactMap(\.stringValue)).count == values.count
        default:
            false
        }
    }
}
