import APIContract
import Domain

extension ExpenseList {
    init?(_ response: ExpenseListResponse) {
        let expenses = response.expenses.compactMap(Expense.init)
        guard expenses.count == response.expenses.count else { return nil }
        self.init(expenses: expenses, total: Money(minorUnits: response.total), count: response.count)
    }
}

extension Expense {
    fileprivate init?(_ response: ExpenseResponse) {
        guard let category = ExpenseCategory(response.category), let day = CalendarDay(response.day)
        else { return nil }
        try? self.init(
            id: response.id,
            title: response.title,
            amount: Money(minorUnits: response.amount),
            category: category,
            day: day,
            location: response.location,
            notes: response.notes
        )
    }
}

extension SaveExpenseRequest {
    init(_ expense: Expense) {
        self.init(
            title: expense.title,
            amount: expense.amount.minorUnits,
            categoryID: expense.category.id,
            day: expense.day.description,
            location: expense.location,
            notes: expense.notes
        )
    }
}

extension ExpenseError {
    init(_ failure: APIClient.Failure) {
        switch failure {
        case .unreachable: self = .serverUnreachable
        case .refused: self = .unexpectedResponse
        }
    }
}
