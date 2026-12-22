public protocol ExpenseRepository: Sendable {
    /// At most `limit` matching expenses: the first ones, or those that follow `page`,
    /// which is `next` from the list before.
    func list(
        _ query: ExpenseQuery, after page: String?, limit: Int
    ) async throws(ExpenseError) -> ExpenseList

    /// Saving an expense whose ID is already known replaces it, so a failed save is safe to repeat.
    func save(_ expense: Expense) async throws(ExpenseError)

    /// Saving a deleted expense again puts it back in its old place.
    func delete(_ id: Expense.ID) async throws(ExpenseError)
}

/// `total` and `count` cover everything that matches, also what is not loaded yet.
public struct ExpenseList: Equatable, Sendable {
    public let expenses: [Expense]
    public let total: Money
    public let count: Int
    /// Asks the repository for the expenses that follow. `nil` when there are none.
    public let next: String?

    public init(expenses: [Expense], total: Money, count: Int, next: String? = nil) {
        self.expenses = expenses
        self.total = total
        self.count = count
        self.next = next
    }

    public func appending(_ page: ExpenseList) -> ExpenseList {
        let known = Set(expenses.map(\.id))
        return ExpenseList(
            expenses: expenses + page.expenses.filter { !known.contains($0.id) },
            total: page.total, count: page.count, next: page.next)
    }

    public func removing(_ ids: Set<Expense.ID>) -> ExpenseList {
        let removed = expenses.filter { ids.contains($0.id) }
        return ExpenseList(
            expenses: expenses.filter { !ids.contains($0.id) },
            total: removed.map(\.amount).reduce(total, -),
            count: count - removed.count,
            next: next)
    }

    public func replacing(_ expense: Expense) -> ExpenseList {
        guard let index = expenses.firstIndex(where: { $0.id == expense.id }) else { return self }
        var edited = expenses
        edited[index] = expense
        return ExpenseList(
            expenses: edited, total: total - expenses[index].amount + expense.amount, count: count,
            next: next)
    }
}

public enum ExpenseError: Error {
    case serverUnreachable
    case unexpectedResponse
}
