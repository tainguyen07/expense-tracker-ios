import Domain
import SwiftUI

struct CategoryIcon: View {
    let icon: ExpenseCategory.Icon
    let tint: ExpenseCategory.Tint
    var size: CGFloat = 36

    var body: some View {
        IconTile(symbol: icon.symbol, color: tint.color, size: size)
    }
}

extension CategoryIcon {
    init(category: ExpenseCategory, size: CGFloat = 36) {
        self.init(icon: category.icon, tint: category.tint, size: size)
    }
}

extension ExpenseCategory.Icon {
    var symbol: String {
        switch self {
        case .cup: "cup.and.saucer"
        case .paw: "pawprint"
        case .forkAndKnife: "fork.knife"
        case .car: "car"
        case .film: "film"
        case .bolt: "bolt"
        case .cross: "cross"
        case .tag: "tag"
        case .receipt: "doc.text"
        case .wallet: "wallet.bifold"
        case .location: "location"
        case .grid: "square.grid.2x2"
        }
    }
}

extension ExpenseCategory.Tint {
    var color: Color {
        switch self {
        case .brown: Color(.Category.brown)
        case .orange: Color(.Category.orange)
        case .green: Color(.Category.green)
        case .blue: Color(.Category.blue)
        case .purple: Color(.Category.purple)
        case .pink: Color(.Category.pink)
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
