import Domain
import SwiftUI

struct ExpenseRow: View {
    let expense: Expense
    var day: String?

    var body: some View {
        HStack(spacing: 12) {
            CategoryIcon(category: expense.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(expense.title)
                    .lineLimit(2)
                Text([expense.category.name, day].compactMap(\.self).joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Text(expense.amount.text)
                .fontWeight(.semibold)
                .monospacedDigit()
                .layoutPriority(1)
        }
        // On iPad a selected row turns its text white, which is unreadable on our pale tint.
        .foregroundStyle(Color(uiColor: .label), Color(uiColor: .secondaryLabel))
        .accessibilityElement(children: .combine)
    }
}
