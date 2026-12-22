import Foundation

public struct SaveExpenseRequest: Codable, Sendable {
    public let title: String
    public let amount: Int
    public let categoryID: UUID
    public let day: String
    public let location: String
    public let notes: String

    public init(title: String, amount: Int, categoryID: UUID, day: String, location: String, notes: String) {
        self.title = title
        self.amount = amount
        self.categoryID = categoryID
        self.day = day
        self.location = location
        self.notes = notes
    }
}

public struct ExpenseResponse: Codable, Sendable {
    public let id: UUID
    public let title: String
    public let amount: Int
    public let category: CategoryResponse
    public let day: String
    public let location: String
    public let notes: String

    public init(
        id: UUID, title: String, amount: Int, category: CategoryResponse, day: String, location: String,
        notes: String
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.category = category
        self.day = day
        self.location = location
        self.notes = notes
    }
}

public struct ExpenseListResponse: Codable, Sendable {
    public let expenses: [ExpenseResponse]
    public let total: Int
    public let count: Int

    public init(expenses: [ExpenseResponse], total: Int, count: Int) {
        self.expenses = expenses
        self.total = total
        self.count = count
    }
}

public struct CategoryResponse: Codable, Sendable {
    public let id: UUID
    public let name: String
    public let icon: String
    public let tint: String

    public init(id: UUID, name: String, icon: String, tint: String) {
        self.id = id
        self.name = name
        self.icon = icon
        self.tint = tint
    }
}
