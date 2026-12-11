import SwiftData
import SwiftUI

struct EditDiaryButton: View {
    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented = true
        } label: {
            Label {
                Text("Edit")
            } icon: {
                Image(systemName: "pencil.line")
                    .accessibilityHidden(true)
            }
        }
        .sheet(isPresented: $isPresented) {
            DiaryFormNavigationView()
        }
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    @Previewable @Query var diaries: [Diary]
    EditDiaryButton()
        .environment(diaries[0])
}
