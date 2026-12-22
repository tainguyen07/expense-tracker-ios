import Domain
import Foundation

extension ExpenseFilter {
    func title(of days: ClosedRange<CalendarDay>?, locale: Locale = .current) -> String {
        guard let days else { return String(localized: "All expenses") }
        let first = days.lowerBound.noon(in: .current)
        if period == .month { return first.formatted(.dateTime.month(.wide).year().locale(locale)) }
        return (first..<days.upperBound.noon(in: .current))
            .formatted(.interval.day().month().year().locale(locale))
    }

    var showsEverything: Bool { period == .all && categories.isEmpty }

    var emptyTitle: LocalizedStringResource {
        if showsEverything { return "No expenses yet" }
        return self == ExpenseFilter(order: order) ? "No expenses this month" : "No matching expenses"
    }

    var emptyAdvice: LocalizedStringResource {
        if showsEverything { return "Add your first expense to see it here." }
        return categories.isEmpty
            ? "Add one, or look at all your expenses."
            : "Choose other categories or dates, or look at all your expenses."
    }
}

extension ExpenseOrder {
    var title: LocalizedStringResource {
        switch self {
        case .newestFirst: "Newest first"
        case .oldestFirst: "Oldest first"
        case .highestAmount: "Highest amount first"
        case .lowestAmount: "Lowest amount first"
        case .category: "Category"
        }
    }

    var isByDay: Bool { self == .newestFirst || self == .oldestFirst }
}
