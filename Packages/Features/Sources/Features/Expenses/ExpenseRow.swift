import Domain
import SwiftUI

struct ExpenseRow: View {
    let expense: Expense
    var day: String?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        AdaptiveStack(spacing: 12) {
            CategoryIcon(category: expense.category)
            AdaptiveStack(spacing: 4) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(expense.title)
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    Text([expense.category.name, day].compactMap(\.self).joined(separator: " · "))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(expense.amount.text)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .layoutPriority(1)
            }
        }
        // On iPad a selected row turns its text white, which is unreadable on our pale tint.
        .foregroundStyle(Color(uiColor: .label), Color(uiColor: .secondaryLabel))
        .accessibilityElement(children: .combine)
    }
}
