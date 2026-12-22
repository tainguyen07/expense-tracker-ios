import Domain
import SwiftUI

struct CategoryLabel: View {
    let category: ExpenseCategory
    var isChosen = false

    var body: some View {
        HStack(spacing: 12) {
            CategoryIcon(category: category)
            Text(category.name).foregroundStyle(Color.primary)
            Spacer()
            if isChosen {
                Image(systemName: "checkmark").fontWeight(.semibold)
            }
        }
    }
}

#Preview {
    List(ExpenseCategory.builtIn) { CategoryLabel(category: $0, isChosen: $0 == .food) }
}
