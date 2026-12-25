import SwiftUI

struct DiaryFormNavigationView: View {
    var body: some View {
        NavigationStack {
            DiaryFormView()
        }
        .recipeFormPresentationHost()
    }
}

#Preview(traits: .modifier(CookleSampleData())) {
    DiaryFormNavigationView()
}
