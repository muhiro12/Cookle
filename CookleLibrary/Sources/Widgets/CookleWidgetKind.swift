import Foundation

/// WidgetKit kind identifiers used to register and reload Cookle widgets.
public enum CookleWidgetKind {
    #if DEBUG
    private static let prefix = "com.muhiro12.Cookle.Debug.Widgets"
    #else
    private static let prefix = "com.muhiro12.Cookle.Widgets"
    #endif

    /// Kind string for the diary widget extension.
    public static let diary: String = "\(prefix).Diary"
    /// Kind string for the recipe widget extension.
    public static let recipe: String = "\(prefix).Recipe"
}
