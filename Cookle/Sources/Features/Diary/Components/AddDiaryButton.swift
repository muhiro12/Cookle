import SwiftUI

struct AddDiaryButton: View {
    @State private var isPresented = false

    var body: some View {
        Button {
            isPresented = true
        } label: {
            DiaryAdditionLabel(title: "Add Diary")
        }
        .sheet(isPresented: $isPresented) {
            DiaryFormNavigationView()
        }
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    AddDiaryButton()
}
