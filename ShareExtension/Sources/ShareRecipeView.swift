import CookleLibrary
import SwiftUI
import UniformTypeIdentifiers

struct ShareRecipeView: View {
    private enum ShareInputError: LocalizedError {
        case invalidText, tooLong

        var errorDescription: String? {
            switch self {
            case .invalidText:
                String(localized: "Share a single selection of recipe text.")
            case .tooLong:
                String(
                    localized: "This recipe text is too long to process. Keep only the recipe details and try again."
                )
            }
        }
    }

    private enum SourceState {
        case loading, ready, failed
    }

    private enum Limits {
        static let maximumInputBytes = 262_144
        static let cornerRadius: CGFloat = 12
        static let sourceMinimumHeight: CGFloat = 180
    }

    let provider: NSItemProvider?
    let attributedText: String?
    let cancel: () -> Void
    let complete: () -> Void

    @State private var source = ""
    @State private var sourceState = SourceState.loading
    @State private var isEditing = false
    @State private var isWorking = false
    @State private var isSaving = false
    @State private var draft = SharedRecipeDraft()
    @State private var task: Task<Void, Never>?
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            formContent
                .disabled(isWorking || isSaving)
                .navigationTitle(isEditing ? Text("Recipe") : Text("Review Recipe Text"))
                .toolbar {
                    toolbar
                }
                .overlay {
                    if isWorking || isSaving {
                        ProgressView()
                            .padding()
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Limits.cornerRadius))
                    }
                }
                .alert(
                    isEditing ? Text("Cannot Save Recipe") : Text("Cannot Infer Recipe"),
                    isPresented: Binding(
                        get: { !errorMessage.isEmpty },
                        set: { if !$0 { errorMessage = "" } }
                    )
                ) {
                    Button("OK", role: .cancel) { errorMessage = "" }
                } message: {
                    Text(errorMessage)
                }
                .task { await loadText() }
                .onDisappear { task?.cancel() }
        }
    }

    @ViewBuilder private var formContent: some View {
        if isEditing {
            draftForm
        } else {
            sourceForm
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") {
                task?.cancel()
                cancel()
            }
            .disabled(isSaving)
        }
        if isEditing {
            ToolbarItem {
                EditButton()
                    .disabled(isSaving)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Create", action: save)
                    .disabled(isSaving || (try? RecipeFormOperations.makeDraft(input: draft.input)) == nil)
            }
        }
    }

    private var sourceForm: some View {
        Form {
            if sourceState == .loading {
                ProgressView()
            } else if sourceState == .ready {
                Section("Source Recipe Text") {
                    TextEditor(text: $source)
                        .frame(minHeight: Limits.sourceMinimumHeight)
                        .accessibilityIdentifier("SharedRecipeSource")
                }
                Section {
                    Button("Create Draft", action: infer)
                        .disabled(source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityIdentifier("SharedRecipeInfer")
                    Button("Enter Manually") { isEditing = true }
                        .accessibilityIdentifier("SharedRecipeManual")
                }
            }
        }
    }

    private var draftForm: some View {
        Form {
            sourceReviewSection
            recipeSection
            ingredientsSection
            stepsSection
            categoriesSection
            Section("Note") {
                TextField("Note", text: $draft.note, axis: .vertical)
            }
        }
    }

    private var sourceReviewSection: some View {
        Section {
            DisclosureGroup("Source Recipe Text") {
                Text(verbatim: source)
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

    private var recipeSection: some View {
        Section("Recipe") {
            TextField("Name", text: $draft.name)
                .accessibilityIdentifier("SharedRecipeName")
            TextField("Serving Size", text: $draft.servingSize)
                .keyboardType(.numberPad)
            TextField("Cooking Time", text: $draft.cookingTime)
                .keyboardType(.numberPad)
        }
    }

    private var ingredientsSection: some View {
        Section("Ingredients") {
            ForEach($draft.ingredients) { $row in
                HStack {
                    TextField("Ingredient", text: $row.ingredient, axis: .vertical)
                    TextField("Amount", text: $row.amount, axis: .vertical)
                }
            }
            .onDelete { draft.ingredients.remove(atOffsets: $0) }
            .onMove { draft.ingredients.move(fromOffsets: $0, toOffset: $1) }
            Button("Add", systemImage: "plus") {
                draft.ingredients.append(.init(ingredient: "", amount: ""))
            }
        }
    }

    private var stepsSection: some View {
        Section("Steps") {
            ForEach($draft.steps) { $row in
                TextField("Steps", text: $row.text, axis: .vertical)
            }
            .onDelete { draft.steps.remove(atOffsets: $0) }
            .onMove { draft.steps.move(fromOffsets: $0, toOffset: $1) }
            Button("Add", systemImage: "plus") {
                draft.steps.append(.init(text: ""))
            }
        }
    }

    private var categoriesSection: some View {
        Section("Categories") {
            ForEach($draft.categories) { $row in
                TextField("Category", text: $row.text, axis: .vertical)
            }
            .onDelete { draft.categories.remove(atOffsets: $0) }
            Button("Add", systemImage: "plus") {
                draft.categories.append(.init(text: ""))
            }
        }
    }
}

private extension ShareRecipeView {
    func loadText() async {
        guard sourceState == .loading else {
            return
        }
        do {
            let text = try await receivedText()
            try Task.checkCancellation()
            guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ShareInputError.invalidText
            }
            guard text.utf8.count <= Limits.maximumInputBytes else {
                throw ShareInputError.tooLong
            }
            source = text
            sourceState = .ready
        } catch is CancellationError {
            return
        } catch {
            sourceState = .failed
            errorMessage = CookleLibraryErrorCopy.description(for: error)
        }
    }

    func receivedText() async throws -> String? {
        guard let provider else {
            return attributedText
        }
        let identifier: String
        if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
            identifier = UTType.plainText.identifier
        } else if provider.hasItemConformingToTypeIdentifier(UTType.text.identifier) {
            identifier = UTType.text.identifier
        } else {
            return nil
        }
        let value = try await provider.loadItem(forTypeIdentifier: identifier, options: nil)
        return value as? String ?? (value as? Data).flatMap { String(data: $0, encoding: .utf8) }
    }

    func infer() {
        guard !isWorking else {
            return
        }
        isWorking = true
        let request = source
        task = Task {
            defer { isWorking = false }
            do {
                guard request.utf8.count <= Limits.maximumInputBytes else {
                    throw ShareInputError.tooLong
                }
                let inference: RecipeInferenceResult
                if #available(iOS 26.0, *) {
                    inference = try await RecipeFoundationModelInferenceOperations.infer(
                        text: request,
                        method: .onDevice
                    )
                } else {
                    let normalized = RecipeInferenceOperations.normalizedInput(request)
                    inference = RecipeInferenceOperations.groundedInference(
                        RecipeInferenceOperations.fallbackInference(from: normalized), sourceText: normalized
                    )
                    guard RecipeInferenceOperations.isMeaningfulInference(inference) else {
                        throw RecipeInferenceError.insufficientContent
                    }
                }
                try Task.checkCancellation()
                draft.apply(inference)
                isEditing = true
            } catch is CancellationError {
                return
            } catch {
                errorMessage = CookleLibraryErrorCopy.description(for: error)
            }
        }
    }

    func save() {
        guard !isSaving else {
            return
        }
        isSaving = true
        task = Task {
            do {
                let validated = try RecipeFormOperations.makeDraft(input: draft.input)
                try await ShareRecipeSaveOperations.create(draft: validated)
                // A committed creation stays successful even if the host leaves.
                complete()
            } catch is CancellationError {
                isSaving = false
            } catch {
                isSaving = false
                errorMessage = CookleLibraryErrorCopy.description(for: error)
            }
        }
    }
}
