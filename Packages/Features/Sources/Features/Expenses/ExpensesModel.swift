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

    enum FailedChange: Equatable {
        case delete(Expense, ExpenseError)
        case undo(Expense, ExpenseError)

        var error: ExpenseError {
            switch self {
            case .delete(_, let error), .undo(_, let error): error
            }
        }
    }

    private(set) var failure: ExpenseError?
    private(set) var today: CalendarDay
    private(set) var deleted: Expense?
    var failedChange: FailedChange?
    var form: ExpenseFormModel?
    var isShowingAccount = false

    private let expenses: any ExpenseRepository
    private let places: any PlaceFinder
    private let currentDay: () -> CalendarDay
    private var loaded: ExpenseList?
    private var beingDeleted: Set<Expense.ID> = []
    private var deletes = 0
    private var undoableDelete = 0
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

    var list: ExpenseList? {
        loaded?.removing(beingDeleted)
    }

    // An alert closes an open sheet, and what was typed in it is lost.
    var failureToShow: FailedChange? {
        form == nil && !isShowingAccount ? failedChange : nil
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
            loaded = list
            failure = nil
        } catch {
            guard load == latestLoad, !Task.isCancelled else { return }
            if loaded?.expenses.isEmpty == true { loaded = nil }
            failure = error
        }
    }

    func show(_ edited: Expense) {
        latestLoad += 1
        loaded = loaded?.replacing(edited)
    }

    func delete(_ expense: Expense) async {
        guard beingDeleted.insert(expense.id).inserted else { return }
        deletes += 1
        let delete = deletes
        do {
            try await expenses.delete(expense.id)
            loaded = loaded?.removing([expense.id])
            beingDeleted.remove(expense.id)
            if deleted == nil || delete > undoableDelete {
                deleted = expense
                undoableDelete = delete
            }
            await load()
        } catch {
            beingDeleted.remove(expense.id)
            failedChange = .delete(expense, error)
        }
    }

    func undoDelete() async {
        guard let expense = deleted else { return }
        await restore(expense)
    }

    private func restore(_ expense: Expense) async {
        deleted = nil
        do {
            try await expenses.save(expense)
            await load()
        } catch {
            if deleted == nil { deleted = expense }
            failedChange = .undo(expense, error)
        }
    }

    func forgetDeleted() {
        deleted = nil
    }

    func retry(_ change: FailedChange) async {
        failedChange = nil
        switch change {
        case .delete(let expense, _): await delete(expense)
        case .undo(let expense, _): await restore(expense)
        }
    }
}
