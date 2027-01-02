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

    private enum Phase: Equatable {
        case preparing, preview, editing, failed(String)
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
    @State private var phase = Phase.preparing
    @State private var isSaving = false
    @State private var draft = SharedRecipeDraft()
    @State private var saveTask: Task<Void, Never>?
    @State private var errorMessage = ""

    var body: some View {
        NavigationStack {
            content
                .disabled(isSaving)
                .navigationTitle(phase == .editing ? Text("Recipe") : Text("New Recipe"))
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    toolbar
                }
                .overlay {
                    if isSaving {
                        ProgressView()
                            .padding()
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Limits.cornerRadius))
                    }
                }
                .alert(
                    Text("Cannot Save Recipe"),
                    isPresented: Binding(
                        get: { !errorMessage.isEmpty },
                        set: { if !$0 { errorMessage = "" } }
                    )
                ) {
                    Button("OK", role: .cancel) { errorMessage = "" }
                } message: {
                    Text(errorMessage)
                }
        }
        .task(id: phase) {
            if phase == .preparing {
                await prepareDraft()
            }
        }
        .onDisappear { saveTask?.cancel() }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .preparing:
            ProgressView("Preparing Recipe…")
        case .preview:
            ShareRecipePreview(draft: draft.preview, source: source) {
                phase = .editing
            }
        case .editing:
            draftForm
        case let .failed(message):
            recoveryForm(message: message)
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel", action: cancel)
                .disabled(isSaving)
        }
        #if os(iOS)
        if phase == .editing {
            ToolbarItem {
                EditButton()
                    .disabled(isSaving)
            }
        }
        #endif
        if phase == .preview || phase == .editing {
            ToolbarItem(placement: .confirmationAction) {
                Button("Create", action: save)
                    .disabled(isSaving || (try? RecipeFormOperations.makeDraft(input: draft.input)) == nil)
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
                #if os(iOS)
                .keyboardType(.numberPad)
            #endif
            TextField("Cooking Time", text: $draft.cookingTime)
                #if os(iOS)
                .keyboardType(.numberPad)
            #endif
        }
    }

    private var ingredientsSection: some View {
        Section("Ingredients") {
            ForEach($draft.ingredients) { $row in
                HStack {
                    TextField("Ingredient", text: $row.ingredient, axis: .vertical)
                    TextField("Amount", text: $row.amount, axis: .vertical)
                    #if os(macOS)
                    rowControls(id: row.id, rows: $draft.ingredients)
                    #endif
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
                HStack {
                    TextField("Steps", text: $row.text, axis: .vertical)
                    #if os(macOS)
                    rowControls(id: row.id, rows: $draft.steps)
                    #endif
                }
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
                HStack {
                    TextField("Category", text: $row.text, axis: .vertical)
                    #if os(macOS)
                    rowControls(id: row.id, rows: $draft.categories)
                    #endif
                }
            }
            .onDelete { draft.categories.remove(atOffsets: $0) }
            Button("Add", systemImage: "plus") {
                draft.categories.append(.init(text: ""))
            }
        }
    }

    #if os(macOS)
    private func rowControls<Row: Identifiable>(
        id: Row.ID, rows: Binding<[Row]>
    ) -> some View {
        HStack {
            Button("Move Up", systemImage: "chevron.up") {
                moveRow(id: id, rows: rows, offset: -1)
            }
            .disabled(rows.wrappedValue.first?.id == id)
            Button("Move Down", systemImage: "chevron.down") {
                moveRow(id: id, rows: rows, offset: 1)
            }
            .disabled(rows.wrappedValue.last?.id == id)
            Button("Delete", systemImage: "minus.circle", role: .destructive) {
                rows.wrappedValue.removeAll { $0.id == id }
            }
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
    }

    private func moveRow<Row: Identifiable>(
        id: Row.ID, rows: Binding<[Row]>, offset: Int
    ) {
        guard let index = rows.wrappedValue.firstIndex(where: { $0.id == id }),
              rows.wrappedValue.indices.contains(index + offset) else {
            return
        }
        rows.wrappedValue.swapAt(index, index + offset)
    }
    #endif

    private func recoveryForm(message: String) -> some View {
        Form {
            Section("Cannot Infer Recipe") {
                Text(verbatim: message)
                Button("Try Again") { phase = .preparing }
                    .disabled(source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("SharedRecipeInfer")
                Button("Enter Manually") { phase = .editing }
                    .accessibilityIdentifier("SharedRecipeManual")
            }
            Section("Source Recipe Text") {
                TextEditor(text: $source)
                    .frame(minHeight: Limits.sourceMinimumHeight)
                    .accessibilityIdentifier("SharedRecipeSource")
            }
        }
    }
}

private extension ShareRecipeView {
    func prepareDraft() async {
        do {
            let text = source.isEmpty ? try await receivedText() : source
            try Task.checkCancellation()
            guard let text else {
                throw ShareInputError.invalidText
            }
            guard text.utf8.count <= Limits.maximumInputBytes else {
                throw ShareInputError.tooLong
            }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                throw ShareInputError.invalidText
            }
            source = text
            guard trimmed.count > 1 else {
                throw RecipeInferenceError.insufficientContent
            }
            let inference = try await infer(text: text)
            try Task.checkCancellation()
            draft.apply(inference)
            phase = .preview
        } catch {
            guard !Task.isCancelled else {
                return
            }
            phase = .failed(CookleLibraryErrorCopy.description(for: error))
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

    func infer(text: String) async throws -> RecipeInferenceResult {
        if #available(iOS 26.0, macOS 26.0, *) {
            return try await RecipeFoundationModelInferenceOperations.infer(text: text, method: .onDevice)
        }
        let normalized = RecipeInferenceOperations.normalizedInput(text)
        let inference = RecipeInferenceOperations.groundedInference(
            RecipeInferenceOperations.fallbackInference(from: normalized),
            sourceText: normalized
        )
        guard RecipeInferenceOperations.isMeaningfulInference(inference) else {
            throw RecipeInferenceError.insufficientContent
        }
        return inference
    }

    func save() {
        guard !isSaving else {
            return
        }
        isSaving = true
        saveTask = Task {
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
