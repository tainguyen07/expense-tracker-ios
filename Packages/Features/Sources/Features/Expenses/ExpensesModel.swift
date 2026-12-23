import Domain
import Observation

@MainActor
@Observable
final class ExpensesModel {
    struct Day: Identifiable {
        let day: CalendarDay
        let expenses: [Expense]
        /// `nil` while some expenses of this day are not loaded yet.
        let total: Money?

        var id: CalendarDay { day }
    }

    private struct Loaded: Equatable {
        var list: ExpenseList
        let filter: ExpenseFilter
        let query: ExpenseQuery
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

    private static let pageSize = 50
    private static let mostPerRequest = 1_000

    var filter = ExpenseFilter()
    private(set) var failure: ExpenseError?
    private(set) var moreFailure: ExpenseError?
    private(set) var today: CalendarDay
    private(set) var deleted: Expense?
    private(set) var opened: Expense?
    var failedChange: FailedChange?
    var form: ExpenseFormModel?
    var isShowingAccount = false
    var isShowingFilter = false

    private let expenses: any ExpenseRepository
    private let places: any PlaceFinder
    private let currentDay: () -> CalendarDay
    private var loaded: Loaded?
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
        loaded?.list.removing(beingDeleted)
    }

    /// The filter that `list` was loaded with, which is not `filter` while a new list is on its way.
    var shownFilter: ExpenseFilter {
        loaded?.filter ?? filter
    }

    var shownDays: ClosedRange<CalendarDay>? {
        loaded?.query.days
    }

    var isOutdated: Bool {
        shownFilter != filter
    }

    // An alert closes an open sheet, and what was typed in it is lost.
    var failureToShow: FailedChange? {
        form == nil && !isShowingAccount && !isShowingFilter ? failedChange : nil
    }

    var days: [Day] {
        guard let list else { return [] }
        let unfinished = list.next != nil ? list.expenses.last?.day : nil
        let isOldestFirst = shownFilter.order == .oldestFirst
        return Dictionary(grouping: list.expenses, by: \.day)
            .map { day, expenses in
                Day(
                    day: day, expenses: expenses,
                    total: day == unfinished ? nil : expenses.map(\.amount).reduce(.zero, +))
            }
            .sorted { isOldestFirst ? $0.day < $1.day : $0.day > $1.day }
    }

    var openedID: Expense.ID? {
        get { opened?.id }
        set {
            guard newValue != opened?.id else { return }
            opened = list?.expenses.first { $0.id == newValue }
        }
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
        let filter = filter
        let query = filter.query(today: today)
        let known = loaded?.query == query ? loaded?.list.expenses.count ?? 0 : 0
        let limit = min(max(Self.pageSize, known), Self.mostPerRequest)
        do {
            let list = try await expenses.list(query, after: nil, limit: limit)
            guard load == latestLoad else { return }
            loaded = Loaded(list: list, filter: filter, query: query)
            if let current = list.expenses.first(where: { $0.id == openedID }) {
                opened = current
            } else if let opened, list.next == nil, query.matches(opened) {
                self.opened = nil
            }
            failure = nil
            moreFailure = nil
        } catch {
            guard load == latestLoad, !Task.isCancelled else { return }
            if loaded?.list.expenses.isEmpty == true { loaded = nil }
            failure = error
        }
    }

    func loadMore() async {
        while let before = loaded, let next = before.list.next {
            do {
                let page = try await expenses.list(before.query, after: next, limit: Self.pageSize)
                guard loaded == before else { continue }
                loaded?.list = before.list.appending(page)
                moreFailure = nil
            } catch {
                guard loaded == before else { continue }
                if !Task.isCancelled { moreFailure = error }
            }
            return
        }
    }

    func keepOnly(_ categories: [ExpenseCategory]) {
        filter.categories.formIntersection(categories.map(\.id))
    }

    func show(_ saved: Expense, isNew: Bool) {
        latestLoad += 1
        if saved.id == openedID { opened = saved }
        if isNew { filter.widen(toShow: saved, today: today) }
        if let shown = loaded {
            loaded?.list =
                shown.query.matches(saved) ? shown.list.replacing(saved) : shown.list.removing([saved.id])
        }
    }

    func delete(_ expense: Expense) async {
        guard beingDeleted.insert(expense.id).inserted else { return }
        if expense.id == openedID { opened = nil }
        deletes += 1
        let delete = deletes
        do {
            try await expenses.delete(expense.id)
            if let list = loaded?.list { loaded?.list = list.removing([expense.id]) }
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
        if deleted?.id == expense.id { deleted = nil }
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
