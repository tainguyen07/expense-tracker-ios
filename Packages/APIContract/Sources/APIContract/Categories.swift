import Foundation

public struct SaveCategoryRequest: Codable, Sendable {
    public let name: String
    public let icon: String
    public let tint: String

    public init(name: String, icon: String, tint: String) {
        self.name = name
        self.icon = icon
        self.tint = tint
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

public struct CustomCategoryResponse: Codable, Sendable {
    public let category: CategoryResponse
    public let expenseCount: Int

    public init(category: CategoryResponse, expenseCount: Int) {
        self.category = category
        self.expenseCount = expenseCount
    }
}

public struct CategoryListResponse: Codable, Sendable {
    public let categories: [CustomCategoryResponse]

    public init(categories: [CustomCategoryResponse]) {
        self.categories = categories
    }
}
