import SwiftUI

extension EnvironmentValues {
    var cookleHorizontalSizeClass: CookleHorizontalSizeClass? {
        #if os(macOS)
        .regular
        #else
        horizontalSizeClass
        #endif
    }

    var cookleEditMode: Binding<CookleEditMode>? {
        get {
            #if os(macOS)
            self[CookleEditModeKey.self]
            #else
            editMode
            #endif
        }
        set {
            #if os(macOS)
            self[CookleEditModeKey.self] = newValue
            #else
            editMode = newValue
            #endif
        }
    }
}

extension View {
    func cookleInlineNavigationTitle() -> some View {
        #if os(macOS)
        self
        #else
        navigationBarTitleDisplayMode(.inline)
        #endif
    }

    func cookleGroupedListStyle() -> some View {
        #if os(macOS)
        listStyle(.inset)
        #else
        listStyle(.insetGrouped)
        #endif
    }

    func cookleNumberKeyboard() -> some View {
        #if os(macOS)
        self
        #else
        keyboardType(.numberPad)
        #endif
    }

    func cookleURLKeyboard() -> some View {
        #if os(macOS)
        self
        #else
        keyboardType(.URL)
        #endif
    }

    func cookleDisableTextAutocapitalization() -> some View {
        #if os(macOS)
        self
        #else
        textInputAutocapitalization(.never)
        #endif
    }

    func cookleDetailPresentation<Content: View>(
        isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        #if os(macOS)
        sheet(isPresented: isPresented, content: content)
        #else
        fullScreenCover(isPresented: isPresented, content: content)
        #endif
    }

    func cookleDetailPresentation<Item: Identifiable, Content: View>(
        item: Binding<Item?>, @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        #if os(macOS)
        sheet(item: item, content: content)
        #else
        fullScreenCover(item: item, content: content)
        #endif
    }
}

extension ToolbarItemPlacement {
    static var cookleLeading: Self {
        #if os(macOS)
        .navigation
        #else
        .topBarLeading
        #endif
    }

    static var cookleTrailing: Self {
        #if os(macOS)
        .primaryAction
        #else
        .topBarTrailing
        #endif
    }

    static var cookleBottomActions: Self {
        #if os(macOS)
        .automatic
        #else
        .bottomBar
        #endif
    }
}
