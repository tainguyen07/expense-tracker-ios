import Domain
import Foundation

struct ExpenseFilter: Equatable {
    enum Period: Hashable {
        case all, week, month
        case custom(ClosedRange<CalendarDay>)
    }

    var period = Period.month
    var categories: Set<ExpenseCategory.ID> = []
    var order = ExpenseOrder.newestFirst

    var changeCount: Int {
        categories.count + (period == .month ? 0 : 1) + (order == .newestFirst ? 0 : 1)
    }

    mutating func toggle(_ category: ExpenseCategory.ID) {
        categories.formSymmetricDifference([category])
    }

    mutating func widen(toShow expense: Expense, today: CalendarDay) {
        if let days = query(today: today).days, !days.contains(expense.day) { period = .all }
        if !categories.contains(expense.category.id) { categories = [] }
    }

    func query(today: CalendarDay, calendar: Calendar = .current) -> ExpenseQuery {
        ExpenseQuery(days: days(around: today, in: calendar), categories: categories, order: order)
    }

    private func days(around today: CalendarDay, in calendar: Calendar) -> ClosedRange<CalendarDay>? {
        switch period {
        case .all: nil
        case .week: today.days(of: .weekOfYear, in: calendar)
        case .month: today.days(of: .month, in: calendar)
        case .custom(let days): days
        }
    }
}

extension CalendarDay {
    fileprivate func days(of unit: Calendar.Component, in calendar: Calendar) -> ClosedRange<CalendarDay> {
        let noon = noon(in: calendar.timeZone)
        guard let interval = calendar.dateInterval(of: unit, for: noon) else { return self...self }
        let first = CalendarDay(interval.start, in: calendar.timeZone)
        let next = CalendarDay(interval.end, in: calendar.timeZone)
        return first...next.advanced(by: -1)
    }
}

extension ClosedRange<CalendarDay> {
    func starting(on day: CalendarDay) -> Self {
        day...Swift.max(day, upperBound)
    }

    func ending(on day: CalendarDay) -> Self {
        Swift.min(day, lowerBound)...day
    }
}
