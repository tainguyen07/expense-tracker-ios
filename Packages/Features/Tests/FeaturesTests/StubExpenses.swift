import Domain
import Foundation
import Synchronization

final class StubExpenses: ExpenseRepository {
    private let answer: @Sendable () async throws(ExpenseError) -> ExpenseList
    private let received = Mutex<[Expense]>([])
    private let removed = Mutex<[Expense.ID]>([])

    init(_ answer: @escaping @Sendable () async throws(ExpenseError) -> ExpenseList = { .stub() }) {
        self.answer = answer
    }

    var saved: [Expense] {
        received.withLock { $0 }
    }

    var deleted: [Expense.ID] {
        removed.withLock { $0 }
    }

    func list() async throws(ExpenseError) -> ExpenseList {
        try await answer()
    }

    func save(_ expense: Expense) async throws(ExpenseError) {
        received.withLock { $0.append(expense) }
        _ = try await answer()
    }

    func delete(_ id: Expense.ID) async throws(ExpenseError) {
        removed.withLock { $0.append(id) }
        _ = try await answer()
    }
}

extension ExpenseList {
    static func stub(_ expenses: Expense...) -> ExpenseList {
        ExpenseList(expenses: expenses, total: expenses.map(\.amount).reduce(.zero, +), count: expenses.count)
    }
}

extension Expense {
    static func stub(_ title: String, _ amount: Int, on day: CalendarDay) throws -> Expense {
        try Expense(
            id: UUID(), title: title, amount: Money(minorUnits: amount), category: .food, day: day)
    }
}

extension CalendarDay {
    static let monday = CalendarDay(Date(timeIntervalSince1970: 1_797_811_200), in: .gmt)
    static let tuesday = monday.advanced(by: 1)
}
