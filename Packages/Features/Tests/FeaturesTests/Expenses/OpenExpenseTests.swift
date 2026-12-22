import Domain
import Testing

@testable import Features

@MainActor
struct OpenExpenseTests {
    private let lunch: Expense
    private let taxi: Expense

    init() throws {
        lunch = try .stub("Lunch", 85_000, on: .tuesday)
        taxi = try .stub("Taxi", 62_000, on: .monday)
    }

    private func loadedModel(_ server: FakeServer) async -> ExpensesModel {
        let model = ExpensesModel(expenses: server, places: StubPlaces(), currentDay: { .tuesday })
        await model.load()
        return model
    }

    @Test func opensAnExpenseOfTheList() async {
        let model = await loadedModel(FakeServer(lunch, taxi))

        model.openedID = taxi.id
        #expect(model.opened == taxi)

        model.openedID = nil
        #expect(model.opened == nil)
    }

    @Test func deletingTheOpenExpenseClosesIt() async {
        let model = await loadedModel(FakeServer(lunch, taxi))
        model.openedID = lunch.id

        await model.delete(lunch)

        #expect(model.opened == nil)
    }

    @Test func deletingAnotherExpenseKeepsTheOpenOne() async {
        let model = await loadedModel(FakeServer(lunch, taxi))
        model.openedID = lunch.id

        await model.delete(taxi)

        #expect(model.opened == lunch)
    }

    @Test func theOpenExpenseShowsAChangeMadeOnAnotherDevice() async throws {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        model.openedID = lunch.id
        let changed = try Expense.stub("Late lunch", 90_000, id: lunch.id, on: .tuesday)

        server.expenses = [changed, taxi]
        await model.load()

        #expect(model.opened == changed)
    }

    @Test func aNewExpenseDoesNotReplaceTheOpenOne() async {
        let model = await loadedModel(FakeServer(lunch))
        model.openedID = lunch.id

        model.show(taxi, isNew: true)

        #expect(model.opened == lunch)
    }

    @Test func anExpenseDeletedOnAnotherDeviceCloses() async {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        model.openedID = lunch.id

        server.expenses = [taxi]
        await model.load()

        #expect(model.opened == nil)
    }

    @Test func theOpenExpenseStaysWhenTheFilterHidesIt() async {
        let model = await loadedModel(FakeServer(lunch, taxi))
        model.openedID = lunch.id

        model.filter.categories = [ExpenseCategory.transportation.id]
        await model.load()

        #expect(model.opened == lunch)
    }

    @Test func theOpenExpenseStaysWhenItMayBeOnALaterPage() async throws {
        let server = FakeServer(lunch)
        let model = await loadedModel(server)
        model.openedID = lunch.id

        server.expenses = try (0..<60).map { try .stub("New \($0)", 1_000, on: .tuesday) } + [lunch]
        await model.load()

        #expect(model.opened == lunch)
    }

    @Test func undoBringsTheOpenExpenseBackToTheList() async {
        let model = await loadedModel(FakeServer(lunch, taxi))
        model.openedID = lunch.id
        await model.delete(lunch)

        await model.undoDelete()

        #expect(model.list?.expenses.contains(lunch) == true)
        #expect(model.opened == nil)
    }
}
