import APIContract
import Domain

extension CustomCategory {
    init?(_ response: CustomCategoryResponse) {
        guard let category = ExpenseCategory(response.category) else { return nil }
        self.init(category: category, expenseCount: response.expenseCount)
    }
}

extension ExpenseCategory {
    init?(_ response: CategoryResponse) {
        guard let icon = Icon(rawValue: response.icon), let tint = Tint(rawValue: response.tint)
        else { return nil }
        try? self.init(id: response.id, name: response.name, icon: icon, tint: tint)
    }
}

extension SaveCategoryRequest {
    init(_ category: ExpenseCategory) {
        self.init(name: category.name, icon: category.icon.rawValue, tint: category.tint.rawValue)
    }
}
