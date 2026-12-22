import Domain
import SwiftUI

struct CategoryPicker: View {
    @Binding var selection: ExpenseCategory
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List(ExpenseCategory.builtIn) { category in
            Button {
                selection = category
                dismiss()
            } label: {
                HStack(spacing: 12) {
                    CategoryIcon(category: category)
                    Text(category.name).foregroundStyle(Color.primary)
                    Spacer()
                    if category == selection {
                        Image(systemName: "checkmark").fontWeight(.semibold)
                    }
                }
            }
            .accessibilityAddTraits(category == selection ? .isSelected : [])
        }
        .navigationTitle("Category")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    @Previewable @State var category = ExpenseCategory.food
    NavigationStack { CategoryPicker(selection: $category) }
}
