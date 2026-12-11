import SwiftData
import SwiftUI

struct DiaryRowContextMenuModifier: ViewModifier {
    @Environment(Diary.self)
    private var diary
    @Environment(\.modelContext)
    private var context
    @Environment(DiaryActionService.self)
    private var diaryActionService

    @State private var isEditPresented = false
    @State private var isDeletePresented = false
    @State private var isErrorPresented = false
    @State private var errorMessage = ""

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .contextMenu {
                Button("Edit", systemImage: "pencil.line") {
                    isEditPresented = true
                }
                Button("Delete", systemImage: "trash", role: .destructive) {
                    isDeletePresented = true
                }
            }
            .confirmationDialog(
                Text(DiaryDeleteCopy.title(for: diary)),
                isPresented: $isDeletePresented
            ) {
                Button("Delete", role: .destructive) {
                    Task {
                        do {
                            try await diaryActionService.delete(
                                context: context,
                                diary: diary
                            )
                        } catch {
                            errorMessage = error.localizedDescription
                            isErrorPresented = true
                        }
                    }
                }
                Button("Cancel", role: .cancel) {
                    // Dismisses the confirmation dialog.
                }
            } message: {
                Text(DiaryDeleteCopy.message(for: diary))
            }
            .alert(
                Text("Cannot Delete Diary"),
                isPresented: $isErrorPresented
            ) {
                Button("OK", role: .cancel) {
                    // Dismisses the alert.
                }
            } message: {
                Text(errorMessage)
            }
            .sheet(isPresented: $isEditPresented) {
                DiaryFormNavigationView()
            }
    }
}

extension View {
    func diaryRowContextMenu(for diary: Diary) -> some View {
        modifier(DiaryRowContextMenuModifier())
            .environment(diary)
    }
}
