import Domain

/// Follows the rules of the server, but keeps everything in memory.
public actor SampleStore {
    private struct Entry {
        var expense: Expense
        let number: Int
        var isDeleted = false
    }

    private var entries: [Expense.ID: Entry] = [:]
    private var categories: [ExpenseCategory.ID: ExpenseCategory]

    public init(expenses: [Expense] = [], categories: [ExpenseCategory] = []) {
        self.categories = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
        for (number, expense) in expenses.enumerated() {
            entries[expense.id] = Entry(expense: expense, number: number)
        }
    }

    func list(_ query: ExpenseQuery, after page: String?, limit: Int) -> ExpenseList {
        let isDescending = query.order == .newestFirst || query.order == .highestAmount
        let matches = entries.values
            .filter { !$0.isDeleted && query.matches($0.expense) }
            .map { (place: place(of: $0, in: query.order), expense: $0.expense) }
            .sorted { isAhead($0.place, of: $1.place, isDescending) }
        let start = page?.split(separator: ",").compactMap { Int($0) }
        let remaining = matches.filter { match in
            start.map { isAhead($0, of: match.place, isDescending) } ?? true
        }
        let shown = remaining.prefix(limit)
        return ExpenseList(
            expenses: shown.map(\.expense),
            total: matches.map(\.expense.amount).reduce(.zero, +),
            count: matches.count,
            next: remaining.count > limit
                ? shown.last?.place.map(String.init).joined(separator: ",") : nil)
    }

    func save(_ expense: Expense) {
        let category = ExpenseCategory.builtIn.first { $0.id == expense.category.id }
        let saved = expense.moved(to: category ?? categories[expense.category.id] ?? .other)
        entries[expense.id] = Entry(
            expense: saved, number: entries[expense.id]?.number ?? entries.count)
    }

    func delete(expense id: Expense.ID) {
        entries[id]?.isDeleted = true
    }

    func customCategories() -> [CustomCategory] {
        let inUse = entries.values.filter { !$0.isDeleted }.map(\.expense.category.id)
        return categories.values.sorted { $0.nameKey < $1.nameKey }.map { category in
            CustomCategory(category: category, expenseCount: inUse.count { $0 == category.id })
        }
    }

    func save(_ category: ExpenseCategory) throws(CategoryError) {
        let others = categories.values.filter { $0.id != category.id }
        guard !(ExpenseCategory.builtIn + others).contains(where: { $0.nameKey == category.nameKey })
        else { throw .nameTaken }
        categories[category.id] = category
        moveExpenses(from: category.id, to: category)
    }

    func delete(category id: ExpenseCategory.ID) {
        categories[id] = nil
        moveExpenses(from: id, to: .other)
    }

    private func moveExpenses(from id: ExpenseCategory.ID, to category: ExpenseCategory) {
        for (key, entry) in entries where entry.expense.category.id == id {
            entries[key]?.expense = entry.expense.moved(to: category)
        }
    }

    private func place(of entry: Entry, in order: ExpenseOrder) -> [Int] {
        let day = Self.firstDay.distance(to: entry.expense.day)
        return switch order {
        case .newestFirst, .oldestFirst: [day, entry.number]
        case .highestAmount, .lowestAmount: [entry.expense.amount.minorUnits, day, entry.number]
        case .category:
            // Ascending, so the name comes first and the newest day has the smallest number.
            entry.expense.category.nameKey.unicodeScalars.map { Int($0.value) } + [-1, -day, -entry.number]
        }
    }

    private static let firstDay = CalendarDay(.distantPast, in: .gmt)

    private func isAhead(_ place: [Int], of other: [Int], _ isDescending: Bool) -> Bool {
        isDescending ? other.lexicographicallyPrecedes(place) : place.lexicographicallyPrecedes(other)
    }
}
