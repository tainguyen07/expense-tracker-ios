import Domain
import Foundation
import Testing

@testable import Features

@MainActor
struct FilterExpensesTests {
    private let lunch: Expense
    private let taxi: Expense
    private let oldCinema: Expense

    init() throws {
        lunch = try .stub("Lunch", 85_000, on: .tuesday)
        taxi = try .stub("Taxi", 62_000, in: .transportation, on: .monday)
        oldCinema = try .stub("Cinema", 210_000, in: .entertainment, on: .monday.advanced(by: -60))
    }

    private func loadedModel(_ server: FakeServer) async -> ExpensesModel {
        let model = ExpensesModel(expenses: server, places: StubPlaces(), currentDay: { .tuesday })
        await model.load()
        return model
    }

    @Test func startsWithTheCurrentMonth() async {
        let model = await loadedModel(FakeServer(lunch, taxi, oldCinema))

        #expect(model.list == .stub(lunch, taxi))

        model.filter.period = .all
        await model.load()
        #expect(model.list == .stub(lunch, taxi, oldCinema))
    }

    @Test func showsOnlyTheChosenCategory() async {
        let model = await loadedModel(FakeServer(lunch, taxi))

        model.filter.toggle(ExpenseCategory.transportation.id)
        await model.load()

        #expect(model.list == .stub(taxi))
    }

    @Test func theOldestDayComesFirstWhenAsked() async {
        let model = await loadedModel(FakeServer(taxi, lunch))

        model.filter.order = .oldestFirst
        await model.load()

        #expect(model.days.map(\.day) == [.monday, .tuesday])
    }

    @Test func keepsTheOldListUnderItsOwnFilterUntilTheNewOneArrives() async {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        server.failure = .serverUnreachable

        model.filter.toggle(ExpenseCategory.transportation.id)
        #expect(model.isOutdated)
        await model.load()

        #expect(model.list == .stub(lunch, taxi))
        #expect(model.shownFilter == ExpenseFilter())
        #expect(model.failure == .serverUnreachable)

        server.failure = nil
        await model.load()
        #expect(model.list == .stub(taxi))
        #expect(model.shownFilter == model.filter)
        #expect(!model.isOutdated)
    }

    @Test func aNewMonthStartsWithItsOwnExpenses() async throws {
        let january = try #require(CalendarDay("2027-01-01"))
        let brunch = try Expense.stub("Brunch", 120_000, on: january)
        var today = CalendarDay.tuesday
        let model = ExpensesModel(
            expenses: FakeServer(brunch, lunch), places: StubPlaces(), currentDay: { today })
        await model.load()
        #expect(model.list == .stub(lunch))

        today = january
        await model.load()

        #expect(model.list == .stub(brunch))
    }

    @Test func stopsFilteringByACategoryThatWasDeleted() {
        let model = ExpensesModel(
            expenses: FakeServer(lunch), places: StubPlaces(), currentDay: { .tuesday })
        model.filter.categories = [ExpenseCategory.food.id, UUID()]

        model.keepOnly([.food, .transportation])

        #expect(model.filter.categories == [ExpenseCategory.food.id])
    }

    @Test func aFailedDeleteWaitsUntilTheFilterIsClosed() async {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        model.isShowingFilter = true

        server.failure = .serverUnreachable
        await model.delete(lunch)

        #expect(model.failureToShow == nil)
        model.isShowingFilter = false
        #expect(model.failureToShow == .delete(lunch, .serverUnreachable))
    }

    @Test func aNewExpenseOutsideTheFilterWidensIt() async {
        let model = await loadedModel(FakeServer(lunch, taxi, oldCinema))
        model.filter.categories = [ExpenseCategory.food.id]
        await model.load()

        model.show(oldCinema, isNew: true)

        #expect(model.filter == ExpenseFilter(period: .all))
    }

    @Test func aNewExpenseInsideTheFilterKeepsIt() async {
        let model = await loadedModel(FakeServer(taxi))
        model.filter.categories = [ExpenseCategory.food.id]

        model.show(lunch, isNew: true)

        #expect(model.filter == ExpenseFilter(categories: [ExpenseCategory.food.id]))
    }

    @Test func anEditThatLeavesTheFilterKeepsIt() async throws {
        let model = await loadedModel(FakeServer(lunch))

        model.show(try .stub("Lunch", 85_000, id: lunch.id, on: oldCinema.day), isNew: false)

        #expect(model.filter == ExpenseFilter())
    }

    @Test func anEditThatLeavesTheFilterLeavesTheListWhenItCannotReload() async throws {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        let edited = try Expense.stub("Lunch", 85_000, id: lunch.id, on: oldCinema.day)
        model.openedID = lunch.id
        server.failure = .serverUnreachable

        model.show(edited, isNew: false)
        await model.load()

        #expect(model.failure == .serverUnreachable)
        #expect(model.list == .stub(taxi))
        #expect(model.opened == edited)
    }

    @Test func editingAnExpenseThatHasLeftTheListKeepsTheFilterAndShowsTheLastVersion() async throws {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        model.openedID = lunch.id
        for title in ["Old lunch", "Older lunch"] {
            let edited = try Expense.stub(title, 85_000, id: lunch.id, on: oldCinema.day)
            server.expenses = [taxi, edited]

            model.show(edited, isNew: false)
            await model.load()

            #expect(model.list == .stub(taxi))
            #expect(model.opened == edited)
        }
        #expect(model.filter == ExpenseFilter())
    }
}
