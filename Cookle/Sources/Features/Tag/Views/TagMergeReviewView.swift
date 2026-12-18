import SwiftUI

struct TagMergeReviewView<T: Tag>: View {
    let review: TagMergeReview<T>
    let impactChanged: Bool
    let isMerging: Bool
    let cancel: () -> Void
    let confirm: () -> Void

    var body: some View {
        List {
            if impactChanged {
                Text(ReviewExampleCopy.changedNotice)
            }
            Section {
                LabeledContent("Keep This Tag", value: review.keptValue)
            }
            Section {
                ForEach(Array(review.matchingTagValues.enumerated()), id: \.offset) { _, value in
                    Text(verbatim: value)
                }
            } header: {
                Text("Tags to Merge")
            } footer: {
                Text(impactMessage)
            }
            Section("Affected Recipes") {
                if review.affectedRecipeNames.isEmpty {
                    Text("None")
                }
                ForEach(Array(review.affectedRecipeNames.enumerated()), id: \.offset) { _, name in
                    Text(verbatim: name)
                }
            }
        }
        .navigationTitle("Merge Duplicate Tags")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                CancelButton(action: cancel)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Merge", action: confirm)
            }
        }
        .disabled(isMerging)
    }

    private var impactMessage: String {
        if review.duplicateCount == 1 {
            return String(
                localized: """
                This will reassign recipes from one matching tag to \(review.keptValue), \
                then delete the duplicate tag.
                """
            )
        }

        return String(
            localized: """
            This will reassign recipes from \(review.duplicateCount) matching tags to \
            \(review.keptValue), then delete the duplicate tags.
            """
        )
    }
}
