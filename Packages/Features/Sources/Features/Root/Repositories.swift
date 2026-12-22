import Domain

public struct Repositories: Sendable {
    let expenses: any ExpenseRepository
    let categories: any CategoryRepository

    public init(expenses: any ExpenseRepository, categories: any CategoryRepository) {
        self.expenses = expenses
        self.categories = categories
    }
}
