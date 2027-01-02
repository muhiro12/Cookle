import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Native text transfer, separate from sharing a reference to this recipe.
struct RecipeContentActions: View {
    @Environment(Recipe.self)
    private var recipe

    var body: some View {
        Button {
            #if os(iOS)
            UIPasteboard.general.string = contentText
            #elseif os(macOS)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(contentText, forType: .string)
            #endif
        } label: {
            Label("Copy Recipe Content", systemImage: "doc.on.doc")
        }
        ShareLink(item: contentText) {
            Label("Share Recipe Content", systemImage: "square.and.arrow.up")
        }
    }

    private var contentText: String {
        RecipeOperations.contentText(
            for: recipe,
            labels: .init(
                servings: String(localized: "Serving Size"),
                cookingTime: String(localized: "Cooking Time (minutes)"),
                ingredients: String(localized: "Ingredients"),
                steps: String(localized: "Steps"),
                categories: String(localized: "Categories"),
                note: String(localized: "Note")
            )
        )
    }
}
