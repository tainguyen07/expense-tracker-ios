import Domain
import Foundation

struct ExpenseDraft: Equatable {
    var title = ""
    var amount = Money.zero
    var category = ExpenseCategory.food
    var day: CalendarDay
    var location = ""
    var notes = ""

    init(day: CalendarDay) {
        self.day = day
    }

    func expense(id: UUID) throws(ExpenseProblems) -> Expense {
        try Expense(
            id: id, title: title, amount: amount, category: category, day: day, location: location,
            notes: notes)
    }
}
