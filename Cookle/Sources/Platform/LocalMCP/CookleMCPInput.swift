import Foundation
import MCP
import SwiftData

@MainActor
struct CookleMCPInput {
    let assembly: CookleAppAssembly
    let access: CookleLocalMCPAccess
    private let arguments: [String: MCP.Value]

    var context: ModelContext {
        assembly.modelContainer.mainContext
    }

    init(
        assembly: CookleAppAssembly,
        access: CookleLocalMCPAccess,
        fields: [CookleMCPField],
        arguments: [String: MCP.Value]
    ) throws {
        guard Set(arguments.keys).isSubset(of: Set(fields.map(\.name))) else {
            throw MCPError.invalidParams("Unknown argument.")
        }
        for field in fields {
            guard let value = arguments[field.name], field.accepts(value) else {
                throw MCPError.invalidParams("Missing or invalid argument: \(field.name)")
            }
        }
        self.assembly = assembly
        self.access = access
        self.arguments = arguments
    }

    static func dateFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        return formatter
    }

    func string(_ field: CookleMCPField) throws -> String {
        guard let value = arguments[field.name]?.stringValue else {
            throw MCPError.invalidParams("Missing string: \(field.name)")
        }
        return value
    }

    func integer(_ field: CookleMCPField) throws -> Int {
        guard let value = arguments[field.name]?.intValue else {
            throw MCPError.invalidParams("Missing integer: \(field.name)")
        }
        return value
    }

    func date() throws -> Date {
        let raw = try string(.date)
        let formatter = Self.dateFormatter()
        guard let date = formatter.date(from: raw), formatter.string(from: date) == raw else {
            throw MCPError.invalidParams("Use a local date in YYYY-MM-DD format.")
        }
        return date
    }

    func recipe() throws -> Recipe {
        let identifier = try string(.recipe)
        guard let recipe = try RecipeStableIdentifierCodec.recipe(from: identifier, context: context) else {
            throw MCPError.invalidParams("Recipe not found. Read the current store again.")
        }
        return recipe
    }

    func validateCurrentRecipe(_ recipe: Recipe) throws {
        let current = try self.recipe()
        guard current.persistentModelID == recipe.persistentModelID,
              !current.isDeleted,
              CookleMCPOutput.recipe(current).objectValue?["revision"]?.stringValue == (try string(.revision)) else {
            throw MCPError.invalidParams("Recipe changed. Read the current recipe again before editing.")
        }
    }

    func diaryFormInput() throws -> DiaryFormInput {
        try .init(
            date: date(),
            breakfasts: recipes(.breakfasts),
            lunches: recipes(.lunches),
            dinners: recipes(.dinners),
            note: string(.note)
        )
    }

    private func recipes(_ field: CookleMCPField) throws -> [Recipe] {
        guard let values = arguments[field.name]?.arrayValue else {
            throw MCPError.invalidParams("Missing recipe IDs.")
        }
        return try DiaryIntentSupport.resolveRecipes(
            stableIdentifiers: values.compactMap(\.stringValue),
            context: context
        )
    }

    func recipeFormInput() throws -> RecipeFormInput {
        try .init(
            name: string(.name),
            servingSize: integer(.servingSize),
            cookingTime: integer(.cookingTime),
            ingredientsText: string(.ingredientsText),
            stepsText: string(.stepsText),
            categoriesText: string(.categoriesText),
            note: string(.note)
        )
    }
}
