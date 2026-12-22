import Domain
import Synchronization

final class FakeServer: ExpenseRepository {
    struct Request: Equatable {
        let query: ExpenseQuery
        let page: String?
        let limit: Int
    }

    private struct State {
        var expenses: [Expense]
        var hidden: Set<Expense.ID> = []
        var failure: ExpenseError?
        var losesTheNextAnswer = false
        var requests: [Request] = []
        var beforeList: @Sendable () async -> Void = {}
        var beforeDelete: @Sendable () async -> Void = {}
        var beforeSave: @Sendable () async -> Void = {}

        func page(_ query: ExpenseQuery, after page: String?, limit: Int) -> ExpenseList {
            func matches(_ expense: Expense) -> Bool {
                !hidden.contains(expense.id) && query.days?.contains(expense.day) != false
                    && (query.categories.isEmpty || query.categories.contains(expense.category.id))
            }
            let matching = expenses.filter(matches)
            let start = expenses.firstIndex { $0.id.uuidString == page }.map { $0 + 1 } ?? 0
            let rest = expenses[start...].filter(matches)
            let shown = Array(rest.prefix(limit))
            return ExpenseList(
                expenses: shown, total: matching.map(\.amount).reduce(.zero, +),
                count: matching.count, next: rest.count > limit ? shown.last?.id.uuidString : nil)
        }
    }

    private let state: Mutex<State>

    init(_ expenses: Expense...) {
        state = Mutex(State(expenses: expenses))
    }

    init(_ expenses: [Expense]) {
        state = Mutex(State(expenses: expenses))
    }

    var failure: ExpenseError? {
        get { state.withLock { $0.failure } }
        set { state.withLock { $0.failure = newValue } }
    }

    var beforeDelete: @Sendable () async -> Void {
        get { state.withLock { $0.beforeDelete } }
        set { state.withLock { $0.beforeDelete = newValue } }
    }

    var beforeSave: @Sendable () async -> Void {
        get { state.withLock { $0.beforeSave } }
        set { state.withLock { $0.beforeSave = newValue } }
    }

    var losesTheNextAnswer: Bool {
        get { state.withLock { $0.losesTheNextAnswer } }
        set { state.withLock { $0.losesTheNextAnswer = newValue } }
    }

    var beforeList: @Sendable () async -> Void {
        get { state.withLock { $0.beforeList } }
        set { state.withLock { $0.beforeList = newValue } }
    }

    var expenses: [Expense] {
        get { state.withLock { $0.expenses } }
        set { state.withLock { $0.expenses = newValue } }
    }

    var requests: [Request] {
        state.withLock { $0.requests }
    }

    func list(
        _ query: ExpenseQuery, after page: String?, limit: Int
    ) async throws(ExpenseError) -> ExpenseList {
        let (answer, failure, beforeList) = state.withLock { state in
            state.requests.append(Request(query: query, page: page, limit: limit))
            return (state.page(query, after: page, limit: limit), state.failure, state.beforeList)
        }
        await beforeList()
        if let failure { throw failure }
        return answer
    }

    func save(_ expense: Expense) async throws(ExpenseError) {
        await beforeSave()
        if let failure { throw failure }
        state.withLock { state in
            state.hidden.remove(expense.id)
            state.expenses = state.expenses.map { $0.id == expense.id ? expense : $0 }
        }
    }

    func delete(_ id: Expense.ID) async throws(ExpenseError) {
        await beforeDelete()
        if let failure { throw failure }
        state.withLock { _ = $0.hidden.insert(id) }
        if losesTheNextAnswer {
            losesTheNextAnswer = false
            throw .serverUnreachable
        }
    }
}
