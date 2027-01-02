//
//  AddRecipeButton.swift
//  Cookle
//
//  Created by Hiromu Nakano on 2024/04/13.
//

import SwiftUI

struct AddRecipeButton: View {
    @Environment(CookleAppLogging.self)
    private var logging
    @Environment(RecipeFormPresenter.self)
    private var recipeFormPresenter

    private let showsDraftMenu: Bool

    var body: some View {
        Group {
            if #available(iOS 26.0, macOS 26.0, *), showsDraftMenu {
                Menu {
                    ForEach(RecipeDraftSource.allCases.filter { $0 != .mealPlanning && $0.isAvailable }) { source in
                        Button {
                            beginRegistration(source: source)
                        } label: {
                            Label(source.title, systemImage: source.systemImage)
                        }
                    }
                } label: {
                    buttonLabel
                } primaryAction: {
                    beginRegistration()
                }
            } else {
                Button {
                    beginRegistration()
                } label: {
                    buttonLabel
                }
            }
        }
    }

    private var buttonLabel: some View {
        Label("Add Recipe", systemImage: "document.badge.plus")
    }

    init(showsDraftMenu: Bool = true) {
        self.showsDraftMenu = showsDraftMenu
    }
}

private extension AddRecipeButton {
    func beginRegistration(source: RecipeDraftSource? = nil) {
        let logger = logging.logger(category: "UIAction", source: #fileID)
        logger.info("add recipe button tapped")
        recipeFormPresenter.present(
            .create,
            draftSource: source
        )
    }
}

#Preview {
    AddRecipeButton()
        .environment(CookleAppLogging.preview())
        .recipeFormPresentationHost()
}
