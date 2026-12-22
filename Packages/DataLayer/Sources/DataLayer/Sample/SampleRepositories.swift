import Domain

public struct SampleExpenseRepository: ExpenseRepository {
    private let store: SampleStore

    public init(store: SampleStore) {
        self.store = store
    }

    public func list(
        _ query: ExpenseQuery, after page: String?, limit: Int
    ) async throws(ExpenseError) -> ExpenseList {
        await store.list(query, after: page, limit: limit)
    }

    public func save(_ expense: Expense) async throws(ExpenseError) {
        await store.save(expense)
    }

    public func delete(_ id: Expense.ID) async throws(ExpenseError) {
        await store.delete(expense: id)
    }
}

public struct SampleCategoryRepository: CategoryRepository {
    private let store: SampleStore

    public init(store: SampleStore) {
        self.store = store
    }

    public func list() async throws(ExpenseError) -> [CustomCategory] {
        await store.customCategories()
    }

    public func save(_ category: ExpenseCategory) async throws(CategoryError) {
        try await store.save(category)
    }

    public func delete(_ id: ExpenseCategory.ID) async throws(ExpenseError) {
        await store.delete(category: id)
    }
}
