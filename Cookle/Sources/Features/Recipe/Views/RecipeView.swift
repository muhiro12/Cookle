//
//  RecipeView.swift
//  Cookle
//
//  Created by Hiromu Nakano on 2024/04/09.
//

import MHPlatform
import MHUI
import SwiftData
import SwiftUI

struct RecipeView: View {
    private static let readingColumnCount: CGFloat = 2

    var isMealPlanningSelection = false

    @Environment(\.dynamicTypeSize)
    private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body)
    private var minimumReadingColumnWidth: CGFloat = 280
    @State private var fitsReadingColumns = false

    @Environment(\.modelContext)
    private var context
    @State private var recordedRecipeID: PersistentIdentifier?

    @Environment(Recipe.self)
    private var recipe
    @Environment(RecipeActionService.self)
    private var recipeActionService
    @Environment(CookleAppLogging.self)
    private var logging

    #if DEBUG
    @Environment(RecipeFormPresenter.self)
    private var recipeFormPresenter
    #endif

    @Environment(\.mhTheme)
    private var theme

    #if DEBUG
    /// Opens the edit form for a capture run without simulated user interaction.
    @State private var hasPresentedCaptureRecipeForm = false
    #endif

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.section) {
            if !isMealPlanningSelection || !recipe.orderedPhotos.isEmpty {
                RecipePhotosSection()
            }
            RecipeOverview(
                servingSize: recipe.servingSize,
                cookingTime: recipe.cookingTime
            )
            AddRecipeToTodayDiaryButton()
                .buttonStyle(.mhPrimary)
            recipeSections
            if !isMealPlanningSelection {
                RecipeSecondaryActions()
            }
            RecipeProvenance(
                createdAt: recipe.createdTimestamp,
                updatedAt: recipe.modifiedTimestamp
            )
        }
        .mhScreen(title: Text(recipe.name))
        .cookleWrappingLargeTitle(Text(recipe.name))
        .cookleRecipeEntityAnnotation(recipe)
        .cookleIdleTimerDisabled()
        #if DEBUG
        .task {
            presentCaptureRecipeFormIfNeeded()
        }
        #endif
        .toolbar {
            if !isMealPlanningSelection {
                ToolbarItem(placement: .primaryAction) {
                    EditRecipeButton()
                }
            }
        }
        .task(id: recipe.persistentModelID) {
            let identifier = recipe.persistentModelID
            guard recordedRecipeID != identifier else {
                return
            }
            recordedRecipeID = identifier
            do {
                try await recipeActionService.recordOpenedRecipe(recipe, context: context)
            } catch {
                if recordedRecipeID == identifier {
                    recordedRecipeID = nil
                }
                let recipeLogger = logging.logger(
                    category: "RecipeDetail",
                    source: #fileID
                )
                recipeLogger.error(
                    "failed to record opened recipe",
                    metadata: [
                        "error": error.localizedDescription
                    ]
                )
            }
        }
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var recipes: [Recipe]
    NavigationStack {
        RecipeView()
            .environment(recipes[0])
    }
}

private extension RecipeView {
    var directionsLayout: AnyLayout {
        if fitsReadingColumns, !dynamicTypeSize.isAccessibilitySize,
           recipe.ingredientObjects?.isEmpty == false, !recipe.steps.isEmpty {
            return AnyLayout(HStackLayout(alignment: .top, spacing: theme.spacing.section))
        }
        return AnyLayout(VStackLayout(alignment: .leading, spacing: theme.spacing.section))
    }

    @ViewBuilder var recipeSections: some View {
        let requiredWidth = minimumReadingColumnWidth * Self.readingColumnCount + theme.spacing.section
        if recipe.ingredientObjects?.isEmpty == false || !recipe.steps.isEmpty {
            directionsLayout {
                RecipeIngredientsSection(presentation: .mhui, linksToIngredients: !isMealPlanningSelection)
                RecipeStepsSection(presentation: .reading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: Bool.self) { geometry in
                geometry.size.width >= requiredWidth
            } action: { fits in
                fitsReadingColumns = fits
            }
        }
        AdvertisementSection(.media)
        if !isMealPlanningSelection {
            RecipeCategoriesSection(presentation: .mhui)
        }
        RecipeNoteSection(presentation: .reading)
        if !isMealPlanningSelection {
            RecipeDiariesSection(presentation: .mhui)
        }
    }

    #if DEBUG
    func presentCaptureRecipeFormIfNeeded() {
        guard CookleCaptureConfiguration.presentsRecipeForm,
              !hasPresentedCaptureRecipeForm else {
            return
        }

        hasPresentedCaptureRecipeForm = true
        recipeFormPresenter.present(
            .edit,
            recipe: recipe
        )
    }
    #endif
}
