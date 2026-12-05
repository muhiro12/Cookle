import SwiftData
import SwiftUI

struct MergeDuplicateTagButton<T: Tag>: View {
    @Environment(T.self)
    private var tag
    @Environment(\.modelContext)
    private var context
    @Environment(TagActionService.self)
    private var tagActionService

    @Query(T.descriptor(.all))
    private var tags: [T]

    @State private var review: TagMergeReview<T>?
    @State private var changedReviewID: UUID?
    @State private var isMerging = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if duplicateCount > 1 {
                Button {
                    reviewMerge()
                } label: {
                    Label("Merge duplicate \(tag.value)", systemImage: "arrow.triangle.merge")
                }
            }
        }
        .sheet(isPresented: isReviewPresented) {
            if let review {
                NavigationStack {
                    TagMergeReviewView(
                        review: review,
                        impactChanged: changedReviewID != nil,
                        isMerging: isMerging,
                        cancel: { self.review = nil },
                        confirm: { merge(review) }
                    )
                    .id(changedReviewID)
                }
                .interactiveDismissDisabled(isMerging)
                .alert("Cannot Merge Tags", isPresented: isErrorPresented(inReview: true)) {
                    Button("OK") {
                        errorMessage = nil
                        self.review = nil
                    }
                } message: {
                    Text(errorMessage ?? "")
                }
            }
        }
        .alert("Cannot Merge Tags", isPresented: isErrorPresented(inReview: false)) {
            Button("OK", role: .cancel) {
                errorMessage = nil
            }
        } message: {
            Text(errorMessage ?? "")
        }
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var ingredients: [Ingredient]
    MergeDuplicateTagButton<Ingredient>()
        .environment(ingredients[0])
}

private extension MergeDuplicateTagButton {
    var duplicateCount: Int {
        TagOperations.duplicateTags(
            matching: tag,
            in: tags
        ).count
    }

    var isReviewPresented: Binding<Bool> {
        .init(
            get: {
                review != nil
            },
            set: { isPresented in
                if isPresented == false {
                    review = nil
                }
            }
        )
    }

    func isErrorPresented(inReview: Bool) -> Binding<Bool> {
        .init(
            get: {
                (review != nil) == inReview && errorMessage != nil
            },
            set: { isPresented in
                if isPresented == false {
                    errorMessage = nil
                }
            }
        )
    }

    func reviewMerge() {
        do {
            changedReviewID = nil
            review = try TagOperations.mergeReview(
                context: context,
                keeping: tag
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func merge(_ reviewedMerge: TagMergeReview<T>) {
        guard !isMerging else {
            return
        }
        isMerging = true
        Task {
            defer { isMerging = false }
            do {
                switch try await tagActionService.mergeDuplicates(
                    context: context,
                    reviewed: reviewedMerge
                ) {
                case .applied:
                    review = nil
                case .changed(let currentReview) where currentReview.hasDuplicates:
                    changedReviewID = UUID()
                    review = currentReview
                case .changed:
                    changedReviewID = nil
                    errorMessage = String(
                        localized: "No matching tags remain to merge. Nothing was changed."
                    )
                case .targetMissing:
                    changedReviewID = nil
                    errorMessage = ReviewExampleCopy.missingMessage(
                        for: reviewedMerge.keptValue
                    )
                }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
