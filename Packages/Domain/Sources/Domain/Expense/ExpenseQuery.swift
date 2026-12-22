public struct ExpenseQuery: Hashable, Sendable {
    /// `nil` means every day.
    public var days: ClosedRange<CalendarDay>?
    /// Empty means every category.
    public var categories: Set<ExpenseCategory.ID>
    public var order: ExpenseOrder

    public init(
        days: ClosedRange<CalendarDay>? = nil, categories: Set<ExpenseCategory.ID> = [],
        order: ExpenseOrder = .newestFirst
    ) {
        self.days = days
        self.categories = categories
        self.order = order
    }

    public func matches(_ expense: Expense) -> Bool {
        days?.contains(expense.day) != false
            && (categories.isEmpty || categories.contains(expense.category.id))
    }
}

public enum ExpenseOrder: String, CaseIterable, Sendable {
    case newestFirst, oldestFirst, highestAmount, lowestAmount, category
}
