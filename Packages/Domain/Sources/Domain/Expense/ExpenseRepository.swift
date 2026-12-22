public protocol ExpenseRepository: Sendable {
    /// Latest day first. Within a day, the latest entry first.
    func list() async throws(ExpenseError) -> ExpenseList

    /// Saving an expense whose ID is already known replaces it, so a failed save is safe to repeat.
    func save(_ expense: Expense) async throws(ExpenseError)

    /// Saving a deleted expense again puts it back in its old place.
    func delete(_ id: Expense.ID) async throws(ExpenseError)
}

public struct ExpenseList: Equatable, Sendable {
    public let expenses: [Expense]
    public let total: Money
    public let count: Int

    public init(expenses: [Expense], total: Money, count: Int) {
        self.expenses = expenses
        self.total = total
        self.count = count
    }

    public func removing(_ ids: Set<Expense.ID>) -> ExpenseList {
        let removed = expenses.filter { ids.contains($0.id) }
        return ExpenseList(
            expenses: expenses.filter { !ids.contains($0.id) },
            total: removed.map(\.amount).reduce(total, -),
            count: count - removed.count)
    }

    public func replacing(_ expense: Expense) -> ExpenseList {
        guard let index = expenses.firstIndex(where: { $0.id == expense.id }) else { return self }
        var edited = expenses
        edited[index] = expense
        return ExpenseList(
            expenses: edited, total: total - expenses[index].amount + expense.amount, count: count)
    }
}

public enum ExpenseError: Error {
    case serverUnreachable
    case unexpectedResponse
}
