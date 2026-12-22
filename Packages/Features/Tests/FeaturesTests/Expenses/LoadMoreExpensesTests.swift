import Domain
import Testing

@testable import Features

@MainActor
struct LoadMoreExpensesTests {
    private let expenses: [Expense]

    init() throws {
        expenses = try (0..<120).map {
            try .stub("Coffee \($0)", 1_000, on: $0 < 30 ? .tuesday : .monday)
        }
    }

    private func loadedModel(_ server: FakeServer) async -> ExpensesModel {
        let model = ExpensesModel(expenses: server, places: StubPlaces(), currentDay: { .tuesday })
        await model.load()
        return model
    }

    @Test func loadsOnePageAtATimeUntilTheEnd() async {
        let model = await loadedModel(FakeServer(expenses))
        #expect(model.list?.expenses == Array(expenses[..<50]))
        #expect(model.list?.count == 120)

        await model.loadMore()
        #expect(model.list?.expenses == Array(expenses[..<100]))

        await model.loadMore()
        #expect(model.list?.expenses == expenses)
        #expect(model.list?.next == nil)
    }

    @Test func hidesTheTotalOfADayThatIsOnlyPartlyLoaded() async {
        let model = await loadedModel(FakeServer(expenses))
        #expect(model.days.map(\.total) == [Money(minorUnits: 30_000), nil])

        await model.loadMore()
        await model.loadMore()
        #expect(model.days.map(\.total) == [Money(minorUnits: 30_000), Money(minorUnits: 90_000)])
    }

    @Test func aReloadKeepsEverythingThatWasLoaded() async {
        let server = FakeServer(expenses)
        let model = await loadedModel(server)
        await model.loadMore()

        await model.load()

        #expect(model.list?.expenses.count == 100)
    }

    @Test func aReloadNeverAsksForMoreThanTheServerAllows() async throws {
        let many = try (0..<1_020).map { try Expense.stub("Coffee \($0)", 1_000, on: .monday) }
        let server = FakeServer(many)
        let model = await loadedModel(server)
        while model.list?.next != nil { await model.loadMore() }

        await model.load()

        #expect(server.requests.last?.limit == 1_000)
        #expect(model.list?.next != nil)
    }

    @Test func aNewFilterStartsAgainWithOnePage() async {
        let server = FakeServer(expenses)
        let model = await loadedModel(server)
        await model.loadMore()

        model.filter.order = .oldestFirst
        await model.load()

        #expect(server.requests.last?.limit == 50)
    }

    @Test func aFailedPageKeepsTheListAndCanBeTriedAgain() async {
        let server = FakeServer(expenses)
        let model = await loadedModel(server)
        server.failure = .serverUnreachable

        await model.loadMore()
        #expect(model.moreFailure == .serverUnreachable)
        #expect(model.failure == nil)
        #expect(model.list?.expenses.count == 50)

        server.failure = nil
        await model.loadMore()
        #expect(model.moreFailure == nil)
        #expect(model.list?.expenses.count == 100)
    }

    @Test(.timeLimit(.minutes(1))) func aFailureStaysOnScreenUntilTheNextAnswer() async {
        let server = FakeServer(expenses)
        let model = await loadedModel(server)
        server.failure = .serverUnreachable
        await model.loadMore()
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        server.failure = nil
        server.beforeList = {
            arrive.finish()
            for await _ in released {}
        }

        async let retry: Void = model.loadMore()
        for await _ in arrived {}
        #expect(model.moreFailure == .serverUnreachable)
        release.finish()
        await retry

        #expect(model.moreFailure == nil)
    }

    @Test func scrollingAwayFromTheEndIsNotAFailure() async {
        let server = FakeServer(expenses)
        let model = await loadedModel(server)
        server.failure = .serverUnreachable

        let page = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            await model.loadMore()
        }
        await page.value

        #expect(model.moreFailure == nil)
    }

    @Test(.timeLimit(.minutes(1))) func aPageOfAnOldListIsNotAddedToTheNewOne() async throws {
        let taxi = try Expense.stub("Taxi", 62_000, in: .transportation, on: .monday)
        let server = FakeServer(expenses + [taxi])
        let model = await loadedModel(server)
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        server.beforeList = {
            arrive.finish()
            for await _ in released {}
        }

        async let page: Void = model.loadMore()
        for await _ in arrived {}
        server.beforeList = {}
        model.filter.toggle(ExpenseCategory.transportation.id)
        await model.load()
        release.finish()
        await page

        #expect(model.list == .stub(taxi))
    }

    @Test func deletingWhileMoreFollowsKeepsTheRightCount() async {
        let model = await loadedModel(FakeServer(expenses))

        await model.delete(expenses[0])

        #expect(model.list?.count == 119)
        #expect(model.list?.expenses.first == expenses[1])
        #expect(model.list?.next != nil)
    }
}
