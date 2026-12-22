import Domain
import Foundation
import Testing

struct ExpenseTests {
    private func expense(
        title: String = "Lunch", amount: Int = 85_000, location: String = "", notes: String = ""
    ) throws -> Expense {
        try Expense(
            id: UUID(),
            title: title,
            amount: Money(minorUnits: amount),
            category: .food,
            day: #require(CalendarDay("2026-12-22")),
            location: location,
            notes: notes
        )
    }

    @Test func dropsSpacesAroundText() throws {
        let expense = try expense(title: " Lunch\n", location: " Ben Thanh ", notes: "\n with Lan ")

        #expect(expense.title == "Lunch")
        #expect(expense.location == "Ben Thanh")
        #expect(expense.notes == "with Lan")
    }

    @Test func reportsEveryProblemAtOnce() {
        #expect(throws: ExpenseProblems([.titleMissing, .amountMissing])) {
            try expense(title: "  ", amount: 0)
        }
        #expect(throws: ExpenseProblems([.titleTooLong, .amountTooLarge, .locationTooLong, .notesTooLong])) {
            try expense(
                title: String(repeating: "a", count: 101),
                amount: 1_000_000_000_000,
                location: String(repeating: "a", count: 101),
                notes: String(repeating: "a", count: 1_001)
            )
        }
    }

    @Test func rejectsANegativeAmount() {
        #expect(throws: ExpenseProblems.amountMissing) { try expense(amount: -1) }
    }

    @Test func acceptsValuesAtTheLimits() throws {
        _ = try expense(title: "a", amount: 1)
        _ = try expense(
            title: String(repeating: "a", count: 100),
            amount: 999_999_999_999,
            location: String(repeating: "a", count: 100),
            notes: String(repeating: "a", count: 1_000)
        )
    }

    @Test func movesToAnotherCategoryAndKeepsEverythingElse() throws {
        let expense = try expense(location: "Ben Thanh", notes: "with Lan")

        let moved = expense.moved(to: .health)

        #expect(moved.category == .health)
        #expect(moved.moved(to: .food) == expense)
    }
}
