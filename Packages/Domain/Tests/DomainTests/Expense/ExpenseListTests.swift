import Domain
import Foundation
import Testing

struct ExpenseListTests {
    private func expense(_ amount: Int) throws -> Expense {
        try Expense(
            id: UUID(), title: "Lunch", amount: Money(minorUnits: amount), category: .food,
            day: #require(CalendarDay("2026-12-22")))
    }

    @Test func removingAnExpenseLowersTheTotalAndTheCount() throws {
        let lunch = try expense(85_000)
        let taxi = try expense(62_000)
        let list = ExpenseList(expenses: [lunch, taxi], total: Money(minorUnits: 500_000), count: 9)

        let rest = list.removing([taxi.id])

        #expect(rest == ExpenseList(expenses: [lunch], total: Money(minorUnits: 438_000), count: 8))
    }

    @Test func removingAnExpenseThatIsNotListedChangesNothing() throws {
        let list = try ExpenseList(expenses: [expense(85_000)], total: Money(minorUnits: 85_000), count: 1)

        #expect(list.removing([UUID()]) == list)
    }
}
