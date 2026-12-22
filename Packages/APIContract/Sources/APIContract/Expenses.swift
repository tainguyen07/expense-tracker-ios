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

public struct ExpenseListRequest: Codable, Sendable {
    public let from: String?
    public let to: String?
    public let category: [UUID]?
    public let order: String?
    /// `next` from the page before.
    public let after: String?
    public let limit: Int?

    public init(
        from: String? = nil, to: String? = nil, category: [UUID]? = nil, order: String? = nil,
        after: String? = nil, limit: Int? = nil
    ) {
        self.from = from
        self.to = to
        self.category = category
        self.order = order
        self.after = after
        self.limit = limit
    }

    public var queryItems: [URLQueryItem] {
        let single = [
            ("from", from), ("to", to), ("order", order), ("after", after),
            ("limit", limit.map(String.init)),
        ]
        return single.compactMap { name, value in value.map { URLQueryItem(name: name, value: $0) } }
            + (category ?? []).map { URLQueryItem(name: "category", value: $0.uuidString) }
    }
}

/// `total` and `count` cover everything that matches, not only the expenses in this answer.
public struct ExpenseListResponse: Codable, Sendable {
    public let expenses: [ExpenseResponse]
    public let total: Int
    public let count: Int
    /// Asks for the page that follows. `nil` on the last page.
    public let next: String?

    public init(expenses: [ExpenseResponse], total: Int, count: Int, next: String?) {
        self.expenses = expenses
        self.total = total
        self.count = count
        self.next = next
    }
}
