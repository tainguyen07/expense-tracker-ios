import Domain
import Foundation
import Testing

struct ExpenseListTests {
    private func expense(_ amount: Int, id: UUID = UUID()) throws -> Expense {
        try Expense(
            id: id, title: "Lunch", amount: Money(minorUnits: amount), category: .food,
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

    @Test func replacingAnExpenseKeepsItsPlaceAndCorrectsTheTotal() throws {
        let lunch = try expense(85_000)
        let taxi = try expense(62_000)
        let cheaperLunch = try expense(80_000, id: lunch.id)
        let list = ExpenseList(expenses: [lunch, taxi], total: Money(minorUnits: 500_000), count: 9)

        let edited = list.replacing(cheaperLunch)

        #expect(
            edited
                == ExpenseList(
                    expenses: [cheaperLunch, taxi], total: Money(minorUnits: 495_000), count: 9))
    }

    @Test func replacingAnExpenseThatIsNotListedChangesNothing() throws {
        let list = try ExpenseList(expenses: [expense(85_000)], total: Money(minorUnits: 85_000), count: 1)

        #expect(try list.replacing(expense(62_000)) == list)
    }

    @Test func addingAPageTakesTheNewerTotalAndSkipsWhatIsAlreadyListed() throws {
        let lunch = try expense(85_000)
        let taxi = try expense(62_000)
        let list = ExpenseList(
            expenses: [lunch], total: Money(minorUnits: 147_000), count: 2, next: "page 2")
        let page = ExpenseList(expenses: [lunch, taxi], total: Money(minorUnits: 500_000), count: 9)

        #expect(
            list.appending(page)
                == ExpenseList(expenses: [lunch, taxi], total: Money(minorUnits: 500_000), count: 9))
    }

    @Test func aChangedListStillKnowsThatMoreFollows() throws {
        let lunch = try expense(85_000)
        let list = ExpenseList(expenses: [lunch], total: lunch.amount, count: 9, next: "page 2")

        #expect(list.removing([lunch.id]).next == "page 2")
        #expect(try list.replacing(expense(80_000, id: lunch.id)).next == "page 2")
    }
}
