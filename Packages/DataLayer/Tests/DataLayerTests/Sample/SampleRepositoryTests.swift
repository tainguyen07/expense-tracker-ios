import Domain
import Foundation
import Testing

@testable import DataLayer

struct SampleRepositoryTests {
    private let expenses: SampleExpenseRepository
    private let categories: SampleCategoryRepository
    private let monday: CalendarDay
    private let coffee: ExpenseCategory

    init() throws {
        let store = SampleStore()
        expenses = SampleExpenseRepository(store: store)
        categories = SampleCategoryRepository(store: store)
        monday = try #require(CalendarDay("2026-12-21"))
        coffee = try ExpenseCategory(id: UUID(), name: "Coffee", icon: .cup, tint: .brown)
    }

    private func expense(
        _ title: String, _ amount: Int, _ category: ExpenseCategory = .food, daysLater: Int = 0,
        id: UUID = UUID()
    ) throws -> Expense {
        try Expense(
            id: id, title: title, amount: Money(minorUnits: amount), category: category,
            day: monday.advanced(by: daysLater))
    }

    private func save(_ saved: Expense...) async throws {
        for expense in saved { try await expenses.save(expense) }
    }

    private func titles(_ query: ExpenseQuery = ExpenseQuery()) async throws -> [String] {
        try await expenses.list(query, after: nil, limit: 50).expenses.map(\.title)
    }

    @Test func ordersByDayThenByWhenItWasAdded() async throws {
        try await save(
            expense("Taxi", 62_000), expense("Lunch", 85_000, daysLater: 1), expense("Tea", 30_000))

        #expect(try await titles() == ["Lunch", "Tea", "Taxi"])
        #expect(try await titles(ExpenseQuery(order: .oldestFirst)) == ["Taxi", "Tea", "Lunch"])
    }

    @Test func ordersByAmount() async throws {
        try await save(expense("Taxi", 62_000), expense("Lunch", 85_000), expense("Tea", 30_000))

        #expect(try await titles(ExpenseQuery(order: .highestAmount)) == ["Lunch", "Taxi", "Tea"])
        #expect(try await titles(ExpenseQuery(order: .lowestAmount)) == ["Tea", "Taxi", "Lunch"])
    }

    @Test func ordersByCategoryNameThenNewestFirst() async throws {
        try await categories.save(coffee)
        try await save(
            expense("Taxi", 62_000, .transportation), expense("Lunch", 85_000),
            expense("Espresso", 40_000, coffee), expense("Dinner", 90_000, daysLater: 1))

        #expect(
            try await titles(ExpenseQuery(order: .category)) == ["Espresso", "Dinner", "Lunch", "Taxi"])
    }

    @Test func filtersByDayAndCategoryAndAddsUpWhatMatches() async throws {
        try await save(
            expense("Old lunch", 50_000), expense("Lunch", 85_000, daysLater: 1),
            expense("Dinner", 15_000, daysLater: 2), expense("Taxi", 62_000, .transportation, daysLater: 2))
        let query = ExpenseQuery(
            days: monday.advanced(by: 1)...monday.advanced(by: 2), categories: [ExpenseCategory.food.id])

        let list = try await expenses.list(query, after: nil, limit: 1)

        #expect(list.expenses.map(\.title) == ["Dinner"])
        #expect(list.total == Money(minorUnits: 100_000))
        #expect(list.count == 2)
    }

    @Test(arguments: ExpenseOrder.allCases)
    func pagesCoverEveryExpenseOnceWhenThePageBeforeChanges(order: ExpenseOrder) async throws {
        let query = ExpenseQuery(order: order)
        for number in 0..<5 {
            try await save(expense("Item \(number)", 10_000 + number / 2, daysLater: number / 2))
        }
        let expected = try await titles(query)

        var list = try await expenses.list(query, after: nil, limit: 2)
        try await expenses.delete(#require(list.expenses.last).id)
        while let next = list.next {
            list = list.appending(try await expenses.list(query, after: next, limit: 2))
        }

        #expect(list.expenses.map(\.title) == expected)
    }

    @Test func aFullLastPageHasNoNextPage() async throws {
        try await save(expense("Taxi", 62_000), expense("Tea", 30_000))

        let list = try await expenses.list(ExpenseQuery(), after: nil, limit: 2)

        #expect(list.expenses.count == 2)
        #expect(list.next == nil)
    }

    @Test func undoingADeletePutsTheExpenseBackInItsPlace() async throws {
        let taxi = try expense("Taxi", 62_000)
        try await save(taxi, expense("Tea", 30_000))

        try await expenses.delete(taxi.id)
        #expect(try await titles() == ["Tea"])

        try await save(taxi)
        #expect(try await titles() == ["Tea", "Taxi"])
    }

    @Test func savingAgainReplacesTheExpense() async throws {
        let taxi = try expense("Taxi", 62_000)
        try await save(taxi, expense("Bus", 7_000, id: taxi.id))

        #expect(try await titles() == ["Bus"])
    }

    @Test func listsCategoriesByNameWithTheirExpenses() async throws {
        let pets = try ExpenseCategory(id: UUID(), name: "books", icon: .paw, tint: .purple)
        try await categories.save(coffee)
        try await categories.save(pets)
        let deleted = try expense("Latte", 45_000, coffee)
        try await save(expense("Espresso", 40_000, coffee), deleted)
        try await expenses.delete(deleted.id)

        #expect(
            try await categories.list() == [
                CustomCategory(category: pets, expenseCount: 0),
                CustomCategory(category: coffee, expenseCount: 1),
            ])
    }

    @Test func anEditedCategoryChangesOnItsExpenses() async throws {
        try await categories.save(coffee)
        try await save(expense("Espresso", 40_000, coffee))
        let tea = try ExpenseCategory(id: coffee.id, name: "Tea", icon: .cup, tint: .green)

        try await categories.save(tea)

        let list = try await expenses.list(ExpenseQuery(), after: nil, limit: 50)
        #expect(list.expenses.map(\.category) == [tea])
    }

    @Test func expensesOfADeletedCategoryMoveToOther() async throws {
        try await categories.save(coffee)
        let deleted = try expense("Latte", 45_000, coffee)
        try await save(expense("Espresso", 40_000, coffee), deleted)
        try await expenses.delete(deleted.id)

        try await categories.delete(coffee.id)
        try await save(deleted)

        let list = try await expenses.list(ExpenseQuery(), after: nil, limit: 50)
        #expect(list.expenses.map(\.category) == [.other, .other])
        #expect(try await categories.list().isEmpty)
    }

    @Test(arguments: ["COFFEE", "food"])
    func refusesACategoryNameThatIsInUse(name: String) async throws {
        try await categories.save(coffee)
        let copy = try ExpenseCategory(id: UUID(), name: name, icon: .cup, tint: .brown)

        await #expect(throws: CategoryError.nameTaken) { try await categories.save(copy) }
        #expect(try await categories.list().map(\.category) == [coffee])
    }

    @Test func aCategoryMayChangeTheCaseOfItsOwnName() async throws {
        try await categories.save(coffee)
        let louder = try ExpenseCategory(id: coffee.id, name: "COFFEE", icon: .cup, tint: .brown)

        try await categories.save(louder)

        #expect(try await categories.list().map(\.category) == [louder])
    }

    @Test func theSampleStartsTodayAndUsesEveryKindOfCategory() async throws {
        let store = try SampleStore.example(today: monday)
        let list = try await SampleExpenseRepository(store: store)
            .list(ExpenseQuery(), after: nil, limit: 100)
        let custom = try await SampleCategoryRepository(store: store).list()

        #expect(list.expenses.first?.day == monday)
        #expect(list.expenses.allSatisfy { $0.day <= monday })
        #expect(
            Set(list.expenses.map(\.category))
                == Set(ExpenseCategory.builtIn).union(custom.map(\.category)))
    }
}
