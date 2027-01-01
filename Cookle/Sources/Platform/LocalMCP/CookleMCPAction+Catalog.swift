import AppKit
import MCP
import MHPlatform

extension CookleMCPAction {
    static var catalog: [Self] {
        let actions: [Self] = [
            .openCookle, .openRecipes, .openRecipe, .searchRecipes, .showSearchResult,
            .showRandomRecipe, .showLastOpenedRecipe, .showTodayDiary, .showDiary,
            .openSettings, .openLicense, .openSubscription, .createRecipe, .updateRecipe,
            .createDiary, .addRecipeToTodayDiary
        ]
        return actions.filter(\.isDiscoverable)
    }

    static var openCookle: Self {
        .init("open_cookle", OpenCookleIntent.self, [], .nonDestructive) { _ in
            NSApp.activate()
            return .bool(true)
        }
    }

    static var openRecipes: Self {
        .init("open_recipes", OpenRecipesIntent.self, [], .nonDestructive) { input in
            try await Self.open(.recipe, input: input)
        }
    }

    static var openRecipe: Self {
        .init("open_recipe", OpenRecipeEntityIntent.self, [.recipe], .nonDestructive) { input in
            let recipe = try input.recipe()
            let identifier = RecipeStableIdentifierCodec.stableIdentifier(for: recipe)
            return try await Self.open(.recipeDetail(identifier), input: input)
        }
    }

    static var openSettings: Self {
        .init("open_settings", OpenSettingsIntent.self, [], .nonDestructive) { input in
            try await Self.open(.settings, input: input)
        }
    }

    static var openLicense: Self {
        .init("open_license", OpenLicenseIntent.self, [], .nonDestructive) { input in
            try await Self.open(.settingsLicense, input: input)
        }
    }

    static var openSubscription: Self {
        .init("open_subscription", OpenSubscriptionIntent.self, [], .nonDestructive) { input in
            try await Self.open(.settingsSubscription, input: input)
        }
    }

    static var searchRecipes: Self {
        .init("search_recipes", SearchRecipesIntent.self, [.searchText], .read) { input in
            try Self.search(input)
        }
    }

    static var showSearchResult: Self {
        .init("show_search_result", ShowSearchResultIntent.self, [.searchText], .nonDestructive) { input in
            let query = try input.string(.searchText)
            let recipes = try RecipeOperations.search(context: input.context, text: query)
            try input.access.show(.recipes(recipes))
            return .array(recipes.map(CookleMCPOutput.recipe))
        }
    }

    static var showRandomRecipe: Self {
        .init("show_random_recipe", ShowRandomRecipeIntent.self, [], .nonDestructive) { input in
            let recipe = try RecipeOperations.randomRecipe(context: input.context)
            try input.access.show(.recipes(recipe.map { [$0] } ?? []))
            return recipe.map(CookleMCPOutput.recipe) ?? .null
        }
    }

    static var showLastOpenedRecipe: Self {
        .init("show_last_opened_recipe", ShowLastOpenedRecipeIntent.self, [], .nonDestructive) { input in
            let recipe = try RecipeOperations.lastOpenedRecipe(context: input.context)
            try input.access.show(.recipes(recipe.map { [$0] } ?? []))
            return recipe.map(CookleMCPOutput.recipe) ?? .null
        }
    }

    static var showTodayDiary: Self {
        .init("show_today_diary", ShowTodayDiaryIntent.self, [], .nonDestructive) { input in
            let diary = try DiaryOperations.diary(on: .now, context: input.context)
            try input.access.show(.diary(diary))
            return diary.map(CookleMCPOutput.diary) ?? .null
        }
    }

    static var showDiary: Self {
        .init("show_diary", ShowDiaryIntent.self, [.date], .nonDestructive) { input in
            let diary = try DiaryOperations.diary(on: input.date(), context: input.context)
            try input.access.show(.diary(diary))
            return diary.map(CookleMCPOutput.diary) ?? .null
        }
    }

    static var createRecipe: Self {
        .init(
            "create_recipe",
            CreateRecipeIntent.self,
            [.name, .servingSize, .cookingTime, .ingredientsText, .stepsText, .categoriesText, .note],
            .nonDestructive
        ) { input in
            let draft = try RecipeIntentDraftBuilder.makeDraft(
                input: input.recipeFormInput(),
                source: .intentCreate,
                logger: input.assembly.services.logging.logger(category: "RecipeDraft", source: #fileID)
            )
            let outcome = try await input.assembly.recipeActionService.create(
                context: input.context, draft: draft, requestReview: false
            )
            return CookleMCPOutput.recipe(outcome.value)
        }
    }

    static var updateRecipe: Self {
        .init(
            "update_recipe",
            UpdateRecipeIntent.self,
            [.recipe, .revision, .name, .servingSize, .cookingTime,
             .ingredientsText, .stepsText, .categoriesText, .note],
            .change,
            detail: "Replace the editable recipe text using the latest revision. Existing photos are preserved."
        ) { input in
            let recipe = try input.recipe()
            try input.validateCurrentRecipe(recipe)
            let draft = try RecipeIntentDraftBuilder.makeDraft(
                input: input.recipeFormInput(),
                source: .intentUpdate,
                logger: input.assembly.services.logging.logger(category: "RecipeDraft", source: #fileID)
            )
            let outcome = try await input.assembly.recipeActionService.update(
                context: input.context,
                recipe: recipe,
                draft: draft,
                requestReview: false,
                validateCurrentRecipe: input.validateCurrentRecipe
            )
            return CookleMCPOutput.recipe(outcome.value)
        }
    }

    static var createDiary: Self {
        .init(
            "create_diary",
            CreateDiaryIntent.self,
            [.date, .breakfasts, .lunches, .dinners, .note],
            .nonDestructive
        ) { input in
            let outcome = try await input.assembly.diaryActionService.create(
                context: input.context, input: input.diaryFormInput()
            )
            return CookleMCPOutput.diary(outcome.value)
        }
    }

    static var addRecipeToTodayDiary: Self {
        .init(
            "add_recipe_to_today_diary",
            AddRecipeToTodayDiaryIntent.self,
            [.recipe, .type],
            .nonDestructive
        ) { input in
            guard let type = try MealType(rawValue: input.string(.type)) else {
                throw MCPError.invalidParams("Invalid meal type.")
            }
            let outcome = try await input.assembly.diaryActionService.add(
                context: input.context, date: .now, recipe: input.recipe(), type: type.diaryType
            )
            return CookleMCPOutput.diary(outcome.value)
        }
    }
}

private extension CookleMCPAction {
    static func open(_ route: CookleRoute, input: CookleMCPInput) async throws -> MCP.Value {
        try Task.checkCancellation()
        NSApp.activate()
        CookleRouteIntentSupport.open(route)
        await input.assembly.services.routePipeline.synchronizePendingRoutesIfPossible()
        return .bool(true)
    }

    static func search(_ input: CookleMCPInput) throws -> MCP.Value {
        let recipes = try RecipeOperations.search(context: input.context, text: input.string(.searchText))
        return .array(recipes.map(CookleMCPOutput.recipe))
    }
}
