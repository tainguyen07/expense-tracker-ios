import Domain
import Foundation
import Synchronization

final class StubCategories: CategoryRepository {
    private struct State {
        var categories: [CustomCategory]
        var problem: CategoryError?
        var saved: [ExpenseCategory] = []
        var hold: (@Sendable () async -> Void)?
        var holdDelete: (@Sendable () async -> Void)?
    }

    private let state: Mutex<State>

    init(_ categories: CustomCategory..., problem: CategoryError? = nil) {
        state = Mutex(State(categories: categories, problem: problem))
    }

    var problem: CategoryError? {
        get { state.withLock { $0.problem } }
        set { state.withLock { $0.problem = newValue } }
    }

    var categories: [CustomCategory] {
        get { state.withLock { $0.categories } }
        set { state.withLock { $0.categories = newValue } }
    }

    var saved: [ExpenseCategory] {
        state.withLock { $0.saved }
    }

    func holdNextList(until release: @escaping @Sendable () async -> Void) {
        state.withLock { $0.hold = release }
    }

    func holdNextDelete(until release: @escaping @Sendable () async -> Void) {
        state.withLock { $0.holdDelete = release }
    }

    func list() async throws(ExpenseError) -> [CustomCategory] {
        let (answer, problem, hold) = state.withLock { state in
            defer { state.hold = nil }
            return (state.categories, state.problem, state.hold)
        }
        await hold?()
        if case .server(let error) = problem { throw error }
        return answer
    }

    func save(_ category: ExpenseCategory) async throws(CategoryError) {
        state.withLock { $0.saved.append(category) }
        if let problem { throw problem }
    }

    func delete(_ id: ExpenseCategory.ID) async throws(ExpenseError) {
        let hold = state.withLock { state in
            defer { state.holdDelete = nil }
            return state.holdDelete
        }
        await hold?()
        if case .server(let error) = problem { throw error }
        categories.removeAll { $0.id == id }
    }
}

extension CustomCategory {
    static func stub(_ name: String, expenseCount: Int = 0) throws -> CustomCategory {
        CustomCategory(
            category: try ExpenseCategory(id: UUID(), name: name, icon: .paw, tint: .purple),
            expenseCount: expenseCount)
    }
}
