import CookleLibrary
import WidgetKit

enum CookleWidgetReloader {
    static func reloadDiaryWidget() {
        reloadTimelines(ofKind: CookleWidgetKind.diary)
    }

    static func reloadTodayDiaryWidget() {
        reloadDiaryWidget()
    }

    static func reloadRecipeWidget() {
        reloadTimelines(ofKind: CookleWidgetKind.recipe)
    }

    static func reloadRecipeWidgets() {
        reloadRecipeWidget()
    }

    private static func reloadTimelines(ofKind kind: String) {
        #if DEBUG
        guard !CookleCaptureEnvironment.isEnabled else {
            return
        }
        #endif
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
    }
}
