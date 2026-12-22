import Domain
import Observation

@MainActor
@Observable
final class ExpensesModel {
    struct Day: Identifiable {
        let day: CalendarDay
        let expenses: [Expense]

        var id: CalendarDay { day }
        var total: Money { expenses.map(\.amount).reduce(.zero, +) }
    }

    private(set) var list: ExpenseList?
    private(set) var failure: ExpenseError?
    private(set) var today: CalendarDay

    private let expenses: any ExpenseRepository
    private let places: any PlaceFinder
    private let currentDay: () -> CalendarDay
    private var latestLoad = 0

    init(
        expenses: any ExpenseRepository, places: any PlaceFinder,
        currentDay: @escaping () -> CalendarDay
    ) {
        self.expenses = expenses
        self.places = places
        self.currentDay = currentDay
        today = currentDay()
    }

    var days: [Day] {
        Dictionary(grouping: list?.expenses ?? [], by: \.day)
            .map { Day(day: $0.key, expenses: $0.value) }
            .sorted { $0.day > $1.day }
    }

    func expense(_ id: Expense.ID) -> Expense? {
        list?.expenses.first { $0.id == id }
    }

    func newExpense() -> ExpenseFormModel {
        ExpenseFormModel(expenses: expenses, places: places, currentDay: currentDay)
    }

    func edit(_ expense: Expense) -> ExpenseFormModel {
        ExpenseFormModel(editing: expense, expenses: expenses, places: places, currentDay: currentDay)
    }

    func load() async {
        today = currentDay()
        latestLoad += 1
        let load = latestLoad
        if list == nil { failure = nil }
        do {
            let list = try await expenses.list()
            guard load == latestLoad else { return }
            self.list = list
            failure = nil
        } catch {
            guard load == latestLoad, !Task.isCancelled else { return }
            if list?.expenses.isEmpty == true { list = nil }
            failure = error
        }
    }
}
