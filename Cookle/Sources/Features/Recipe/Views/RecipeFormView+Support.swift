import MHPlatform
import MHUI
import SwiftUI
import TipKit

extension RecipeFormView {
    @ViewBuilder var formSections: some View {
        @Bindable var bindableModel = formModel

        if let status = bindableModel.generationStatus {
            Section {
                RecipeGenerationStatusView(status: status, isCompleted: true)
            } header: {
                Text("AI-Generated Draft")
            }
        }

        if !bindableModel.importSourceText.isEmpty {
            Section {
                DisclosureGroup("Source Recipe Text") {
                    Text(verbatim: bindableModel.importSourceText)
                        .textSelection(.enabled)
                }
            } footer: {
                Text(
                    """
                    Review extracted ingredients, amounts, steps, and source details before saving. \
                    Source text remains available while this form is open.
                    """
                )
            }
        }

        if currentEditMode != .active {
            RecipeFormNameSection(
                $bindableModel.name,
                showsQuickCaptureHint: bindableModel.isCreateFlow
            )
        }
        RecipeFormPhotosSection(
            $bindableModel.photos,
            addPhotoTip: currentRecipeFormTip(
                for: imagePlaygroundTip,
                isEligible: bindableModel.shouldShowImagePlaygroundTip
            )
        )
        if currentEditMode != .active {
            RecipeFormServingSizeSection($bindableModel.servingSize)
            RecipeFormCookingTimeSection($bindableModel.cookingTime)
        }
        RecipeFormIngredientsSection($bindableModel.ingredients)
            .id(Self.ingredientsSectionID)
        RecipeFormStepsSection($bindableModel.steps)
        RecipeFormCategoriesSection($bindableModel.categories)
        if currentEditMode != .active {
            RecipeFormNoteSection($bindableModel.note)
        }
        Section {
            Button {
                withAnimation {
                    currentEditMode = currentEditMode.isEditing ? .inactive : .active
                }
            } label: {
                currentEditMode == .inactive ? Text("Change Order or Delete Row") : Text("Done Edit")
            }
            .cookleButtonRowContent(alignment: .center)
            .mhRow()
        }
        .environment(\.cookleEditMode, .constant(.inactive))
    }

    @ToolbarContentBuilder var toolbarItems: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            CancelButton(action: cancelForm)
                .disabled(formModel.isSaving)
                .alert(
                    Text("Discard Changes?"),
                    isPresented: Binding(
                        get: {
                            isDiscardChangesDialogPresented
                        },
                        set: { isPresented in
                            isDiscardChangesDialogPresented = isPresented
                        }
                    )
                ) {
                    Button("Discard", role: .destructive) {
                        dismiss()
                    }
                    Button("Keep Editing", role: .cancel) {
                        // Dismisses the alert.
                    }
                } message: {
                    Text("You will lose any unsaved changes.")
                }
        }
        switch currentEditMode {
        case .active:
            ToolbarItem {
                DoneButton {
                    withAnimation {
                        currentEditMode = .inactive
                    }
                }
            }
        default:
            importToolbarItem
            undoImportToolbarItem
            restoreToolbarItem
            confirmationToolbarItem
        }
    }

    @ToolbarContentBuilder var importToolbarItem: some ToolbarContent {
        if #available(iOS 26.0, macOS 26.0, *) {
            ToolbarItem(placement: .cookleBottomActions) {
                Menu {
                    ForEach(RecipeDraftSource.allCases.filter(\.isAvailable)) { source in
                        Button {
                            formModel.draftSource = source
                        } label: {
                            Label(source.title, systemImage: source.systemImage)
                        }
                    }
                } label: {
                    Label("Recipe Tools", systemImage: "wand.and.stars")
                }
                .disabled(formModel.isSaving)
                .cooklePopoverTip(
                    currentRecipeFormTip(
                        for: inferRecipeFromTextTip,
                        isEligible: formModel.shouldShowInferRecipeFromTextTip
                    ),
                    arrowEdge: .bottom
                )
            }
        }
    }

    @ToolbarContentBuilder var undoImportToolbarItem: some ToolbarContent {
        if formModel.inferenceApplication != nil {
            ToolbarItem(placement: .cookleBottomActions) {
                Button {
                    undoImport()
                } label: {
                    Label("Undo Recipe Draft", systemImage: "arrow.uturn.backward")
                }
                .disabled(formModel.isSaving)
            }
        }
    }

    @ToolbarContentBuilder var restoreToolbarItem: some ToolbarContent {
        if formModel.restorePolicy.isRestoreAvailable {
            ToolbarItem(placement: .cookleTrailing) {
                Button("Restore Draft", systemImage: "arrow.counterclockwise") {
                    restoreDraft()
                }
                .disabled(formModel.isSaving)
            }
        }
    }

    @ToolbarContentBuilder var confirmationToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button {
                Task {
                    guard let result = await formModel.save(
                        context: context,
                        recipeActionService: recipeActionService,
                        draftLogger: logging.logger(
                            category: "RecipeDraft",
                            source: #fileID
                        )
                    ) else {
                        return
                    }
                    if case .created(let createdRecipe) = result {
                        navigationModel.selectedRecipe = createdRecipe
                        navigationModel.selectedTab = .recipe
                    }
                    dismiss()
                }
            } label: {
                switch type {
                case .create,
                     .duplicate:
                    Label("Create", systemImage: "checkmark")
                case .edit:
                    Label("Update", systemImage: "checkmark")
                }
            }
            .disabled(formModel.isSaving || (try? formModel.makeDraft()) == nil)
        }
    }

    var isErrorPresentedBinding: Binding<Bool> {
        .init(
            get: {
                formModel.errorMessage != nil
            },
            set: { isPresented in
                if isPresented == false {
                    formModel.errorMessage = nil
                }
            }
        )
    }

    /// Places the capture run at the editable ingredients and steps without user interaction.
    func scrollToCaptureSectionIfNeeded(
        using scrollProxy: ScrollViewProxy
    ) async {
        #if DEBUG
        guard CookleCaptureConfiguration.presentsRecipeForm,
              !formModel.ingredients.isEmpty else {
            return
        }
        try? await Task.sleep(for: .seconds(1))
        scrollProxy.scrollTo(
            Self.ingredientsSectionID,
            anchor: .top
        )
        #endif
    }

    func currentRecipeFormTip<T: Tip>(
        for tip: T,
        isEligible: Bool
    ) -> (any Tip)? {
        guard isEligible else {
            return nil
        }

        if formModel.shouldShowInferRecipeFromTextTip {
            return inferRecipeFromTextTip.id == tip.id ? tip : nil
        }
        if formModel.shouldShowImagePlaygroundTip {
            return imagePlaygroundTip.id == tip.id ? tip : nil
        }

        return nil
    }

    func observeInferRecipeFromTextTipEligibility() async {
        await MainActor.run {
            formModel.updateInferRecipeFromTextTipEligibility(
                inferRecipeFromTextTip.shouldDisplay
            )
        }

        for await shouldDisplay in inferRecipeFromTextTip.shouldDisplayUpdates {
            await MainActor.run {
                formModel.updateInferRecipeFromTextTipEligibility(
                    shouldDisplay
                )
            }
        }
    }

    func observeImagePlaygroundTipEligibility() async {
        await MainActor.run {
            formModel.updateImagePlaygroundTipEligibility(
                imagePlaygroundTip.shouldDisplay
            )
        }

        for await shouldDisplay in imagePlaygroundTip.shouldDisplayUpdates {
            await MainActor.run {
                formModel.updateImagePlaygroundTipEligibility(
                    shouldDisplay
                )
            }
        }
    }

    func restoreDraft() {
        guard formModel.isSaving == false else {
            return
        }

        if formModel.restorePolicy.requiresOverwriteConfirmation {
            isRestoreDraftDialogPresented = true
            return
        }

        formModel.restoreSnapshot()
    }

    /// Undoes the latest import at once, or asks first when undoing it would
    /// also discard changes made after the import.
    func undoImport() {
        guard formModel.isSaving == false else {
            return
        }

        if formModel.hasEditsSinceInference {
            isUndoImportDialogPresented = true
            return
        }

        formModel.undoInference()
    }

    func cancelForm() {
        guard formModel.isSaving == false else {
            return
        }
        guard formModel.hasUnsavedChanges else {
            dismiss()
            return
        }

        isDiscardChangesDialogPresented = true
    }
}
