public protocol CategoryRepository: Sendable {
    /// The categories the user made, by name.
    func list() async throws(ExpenseError) -> [CustomCategory]

    /// Saving a category whose ID is already known replaces it, so a failed save is safe to repeat.
    func save(_ category: ExpenseCategory) async throws(CategoryError)

    /// Expenses of a deleted category move to Other.
    func delete(_ id: ExpenseCategory.ID) async throws(ExpenseError)
}

public struct CustomCategory: Hashable, Identifiable, Sendable {
    public let category: ExpenseCategory
    public let expenseCount: Int

    public var id: ExpenseCategory.ID { category.id }

    public init(category: ExpenseCategory, expenseCount: Int) {
        self.category = category
        self.expenseCount = expenseCount
    }
}

public enum CategoryError: Error, Equatable {
    case nameTaken
    case server(ExpenseError)
}
