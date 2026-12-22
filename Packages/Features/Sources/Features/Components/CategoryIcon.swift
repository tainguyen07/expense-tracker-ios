import Domain
import SwiftUI

struct CategoryIcon: View {
    let category: ExpenseCategory
    @ScaledMetric private var size = 36

    var body: some View {
        Image(systemName: category.icon.symbol)
            .foregroundStyle(category.tint.color)
            .frame(width: size, height: size)
            .background(category.tint.color.opacity(0.14), in: .rect(cornerRadius: size / 3.6))
            .accessibilityHidden(true)
    }
}

extension ExpenseCategory.Icon {
    var symbol: String {
        switch self {
        case .forkAndKnife: "fork.knife"
        case .car: "car"
        case .film: "film"
        case .bolt: "bolt"
        case .cross: "cross"
        case .grid: "square.grid.2x2"
        }
    }
}

extension ExpenseCategory.Tint {
    var color: Color {
        switch self {
        case .orange: Color(.Category.orange)
        case .blue: Color(.Category.blue)
        case .pink: Color(.Category.pink)
        case .brown: Color(.Category.brown)
        case .green: Color(.Category.green)
        case .gray: Color(.Category.gray)
        }
    }
}

#Preview {
    VStack(alignment: .leading) {
        ForEach(ExpenseCategory.builtIn) { category in
            HStack {
                CategoryIcon(category: category)
                Text(category.name)
            }
        }
    }
}
