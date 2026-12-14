import SwiftData
import SwiftUI

@available(iOS 26.0, *)
struct MealPlanningView: View {
    private enum Layout {
        static let conversationSpacing = 16.0
        static let replySpacing = 12.0
        static let bubbleInset = 10.0
        static let bubbleRadius = 14.0
        static let composerLines = 1...4
        static let composerInset = 8.0
        static let inputPadding = 12.0
        static let inputHeight = 48.0
    }

    let model: RecipeFormModel
    var onDraftReady: (() -> Void)?

    @Environment(\.modelContext)
    private var context
    @Query(sort: \Recipe.modifiedTimestamp, order: .reverse)
    private var recipes: [Recipe]

    @Environment(\.dismiss)
    private var dismiss
    @FocusState private var isComposing: Bool
    @State private var conversation = MealPlanningConversation()
    @State private var method = RecipeDraftSource.mealPlanning.recommendedMethod
    @State private var message = ""
    @State private var task: Task<Void, Never>?
    @State private var error: RecipeModelInferenceError?
    @State private var recipeRequest: MealPlanningRecipeRequest?
    @State private var usesLibrary = true
    @State private var dishName = ""
    @State private var isEnteringDish = false
    @State private var requestsMethodSelection = false

    var body: some View {
        NavigationStack {
            chat
                .navigationTitle("Plan a Meal")
                .navigationBarTitleDisplayMode(.inline)
                .scrollDismissesKeyboard(.interactively)
                .safeAreaBar(edge: .bottom) {
                    composer
                }
                .toolbar {
                    planningToolbar
                }
                .navigationDestination(item: $recipeRequest) { request in
                    InferRecipeFormView(
                        model: model,
                        source: .generation,
                        mealPlan: request,
                        onInferenceApplied: finishDraft
                    )
                }
                .navigationDestination(for: Recipe.ID.self) { identifier in
                    if let recipe = recipes.first(where: { $0.id == identifier }) {
                        RecipeView(isMealPlanningSelection: true)
                            .environment(recipe)
                    } else {
                        ContentUnavailableView("Recipe Unavailable", systemImage: "book.closed")
                    }
                }
        }
        .alert("Enter a Dish Name", isPresented: $isEnteringDish) {
            TextField("Dish Name", text: $dishName)
            Button("Continue") {
                review(dishName.trimmingCharacters(in: .whitespacesAndNewlines))
            }
            .disabled(dishName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            Button("Cancel", role: .cancel) { isEnteringDish = false }
        }
        .alert(Text("Couldn’t Continue the Conversation"), isPresented: .init(
            get: { error != nil },
            set: { presented in
                if !presented {
                    error = nil
                }
            }
        )) {
            if error == .contextLimit {
                Button("Start a New Conversation", role: .destructive) {
                    conversation = .init()
                }
            }
            Button("OK", role: .cancel) { error = nil }
        } message: {
            if error == .contextLimit {
                Text("This conversation is too long. Start a new one with the details you want to keep.")
            } else if error == .retry || error == .rejectedInput || error == .unsupportedLanguage {
                Text("Try rephrasing your message. Your conversation is still here.")
            } else if error == .unavailable {
                Text("This device is currently unavailable for AI processing.")
            } else if let error {
                Text(error.localizedDescription)
            }
        }
        .onDisappear {
            task?.cancel()
        }
    }
}

@available(iOS 26.0, *)
private extension MealPlanningView {
    @ToolbarContentBuilder var planningToolbar: some ToolbarContent {
        if let turn = conversation.turns.last {
            ToolbarItem(placement: .primaryAction) {
                draftMenu(for: turn)
            }
        }
        ToolbarItem(placement: .cancellationAction) {
            CancelButton {
                task?.cancel()
                dismiss()
            }
        }
    }

    var chat: some View {
        ScrollViewReader { proxy in
            ScrollView {
                chatContent
            }
            .onChange(of: requestsMethodSelection) {
                if requestsMethodSelection {
                    proxy.scrollTo("processingMethods", anchor: .top)
                    requestsMethodSelection = false
                }
            }
            .onChange(of: task != nil) {
                if task != nil {
                    proxy.scrollTo("pending", anchor: .bottom)
                } else if let last = conversation.turns.last {
                    proxy.scrollTo(last.id, anchor: .top)
                }
            }
        }
    }

    var chatContent: some View {
        VStack(alignment: .leading, spacing: Layout.conversationSpacing) {
            planningSettings
                .id("processingMethods")
            Text("AI suggestions may contain mistakes. Check ingredients and cooking instructions.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            if conversation.turns.isEmpty, task == nil {
                introduction
            }
            ForEach(conversation.turns) { turn in
                exchange(turn)
                    .id(turn.id)
            }
            if task != nil {
                questionBubble(message)
                ProgressView("Thinking…")
                    .id("pending")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }

    var planningSettings: some View {
        VStack(alignment: .leading) {
            Toggle("Use My Recipes and Diary", isOn: $usesLibrary)
                .disabled(task != nil)
            RecipeProcessingMethodView(
                method: $method,
                source: .mealPlanning,
                isLoading: task != nil,
                usesPlanningLibrary: usesLibrary
            )
        }
    }

    var introduction: some View {
        ContentUnavailableView {
            Label("What would you like to cook?", systemImage: "fork.knife")
        } description: {
            Text("Start with what you ate, what’s in the fridge, or how much time you have.")
        }
    }

    var composer: some View {
        let availability = RecipeDraftSource.mealPlanning.processingAvailability
        return VStack(alignment: .leading, spacing: Layout.composerInset) {
            if task == nil, !availability.isUsable(method) {
                MealPlanningMethodRecoveryView(method: method, availability: availability) {
                    isComposing = false
                    requestsMethodSelection = true
                }
            }
            HStack(alignment: .bottom) {
                TextField("Message", text: task == nil ? $message : .constant(""), axis: .vertical)
                    .lineLimit(Layout.composerLines)
                    .focused($isComposing)
                    .padding(.horizontal)
                    .padding(.vertical, Layout.inputPadding)
                    .frame(maxWidth: .infinity, minHeight: Layout.inputHeight)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .disabled(task != nil)
                if let task {
                    Button("Stop", systemImage: "stop.fill") {
                        task.cancel()
                    }
                } else {
                    Button("Send", systemImage: "arrow.up", action: send)
                        .disabled(!availability.canSubmit(message, method: method, isLoading: false))
                }
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.circle)
            .controlSize(.large)
        }
        .padding(.horizontal)
        .padding(.bottom, Layout.composerInset)
    }

    var canReviewDish: Bool {
        task == nil && method != nil && message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func exchange(_ turn: MealPlanningConversation.Turn) -> some View {
        let matches = turn.savedRecipes.compactMap { reference in
            recipes.first { $0.id == reference.id }
        }
        return VStack(alignment: .leading, spacing: Layout.replySpacing) {
            questionBubble(turn.question)
            Text(verbatim: turn.displayReply)
                .textSelection(.enabled)
                .accessibilityIdentifier("mealPlanningReply")
            if !matches.isEmpty {
                Text("From Your Recipes")
                    .font(.subheadline.weight(.semibold))
                ForEach(matches) { recipe in
                    NavigationLink(value: recipe.id) {
                        Label(recipe.name, systemImage: "book")
                    }
                    .buttonStyle(.bordered)
                    .accessibilityHint(Text("Open saved recipe"))
                    .accessibilityIdentifier("mealPlanningSavedRecipe")
                }
            }
            draftSuggestions(for: turn)
        }
    }

    @ViewBuilder
    func draftSuggestions(for turn: MealPlanningConversation.Turn) -> some View {
        let dishes = turn.draftSuggestions
        if !dishes.isEmpty {
            Text("Create Recipe Draft with AI")
                .font(.subheadline.weight(.semibold))
            ForEach(dishes, id: \.self) { dish in
                Button {
                    review(dish)
                } label: {
                    Label(dish, systemImage: "text.badge.plus")
                }
                .buttonStyle(.bordered)
                .accessibilityHint(Text("Create Recipe Draft with AI"))
                .accessibilityIdentifier("mealPlanningDraftSuggestion")
                .disabled(!canReviewDish)
            }
        }
    }

    func draftMenu(for turn: MealPlanningConversation.Turn) -> some View {
        Menu {
            ForEach(turn.dishes, id: \.self) { dish in
                Button(dish) {
                    review(dish)
                }
            }
            Button("Enter a Dish Name") {
                dishName = ""
                isEnteringDish = true
            }
        } label: {
            Label("Create Recipe Draft with AI", systemImage: "text.badge.plus")
        }
        .accessibilityIdentifier("mealPlanningDraftMenu")
        .disabled(!canReviewDish)
    }

    func questionBubble(_ question: String) -> some View {
        Text(verbatim: question)
            .textSelection(.enabled)
            .padding(Layout.bubbleInset)
            .background(.quaternary, in: .rect(cornerRadius: Layout.bubbleRadius))
            .frame(maxWidth: .infinity, alignment: .trailing)
    }

    func finishDraft() {
        if let onDraftReady {
            onDraftReady()
        } else {
            dismiss()
        }
    }

    func review(_ dish: String) {
        guard let method else {
            return
        }
        recipeRequest = .init(dish: dish, conversation: conversation, method: method)
    }

    func send() {
        let question = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, task == nil, let method else {
            return
        }
        let availability = RecipeDraftSource.mealPlanning.processingAvailability
        if let reason = availability.status(for: method).unavailableReason(for: method) {
            error = reason
            return
        }
        isComposing = false
        task = Task { @MainActor in
            defer {
                task = nil
            }
            do {
                let library = usesLibrary ? try MealPlanningLibrary(
                    recipes: recipes,
                    context: context,
                    question: question,
                    previousQuestions: conversation.turns.map(\.question).joined(separator: "\n")
                ) : nil
                let reply = try await MealPlanningOperations.response(
                    to: question,
                    in: conversation,
                    method: method,
                    libraryContext: try library?.promptContext()
                )
                try Task.checkCancellation()
                conversation.append(
                    question: question,
                    reply: reply,
                    library: library
                )
                message = ""
            } catch {
                guard !Task.isCancelled, !(error is CancellationError) else {
                    return
                }
                self.error = method.inferenceError(error)
            }
        }
    }
}
