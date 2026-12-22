import Domain
import SwiftUI

struct CategoryChips: View {
    @Binding var chosen: Set<ExpenseCategory.ID>
    let categories: [ExpenseCategory]

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                if chosen.isEmpty {
                    Chip(title: String(localized: "All"), isChosen: true) {}
                }
                ForEach(chosenFirst) { category in
                    Chip(title: category.name, isChosen: chosen.contains(category.id)) {
                        chosen.formSymmetricDifference([category.id])
                    }
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .animation(.default, value: chosen)
    }

    private var chosenFirst: [ExpenseCategory] {
        categories.filter { chosen.contains($0.id) } + categories.filter { !chosen.contains($0.id) }
    }
}
