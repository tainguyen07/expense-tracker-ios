import Domain
import Synchronization
import Testing

@testable import Features

@MainActor
struct ExpensesModelTests {
    private func model(
        _ expenses: StubExpenses, today: @escaping () -> CalendarDay = { .tuesday }
    ) -> ExpensesModel {
        ExpensesModel(expenses: expenses, places: StubPlaces(), currentDay: today)
    }

    @Test func groupsExpensesByDayWithATotalForEach() async throws {
        let lunch = try Expense.stub("Lunch", 85_000, on: .tuesday)
        let taxi = try Expense.stub("Taxi", 62_000, on: .tuesday)
        let cinema = try Expense.stub("Cinema", 210_000, on: .monday)
        let model = model(StubExpenses { .stub(lunch, taxi, cinema) })

        await model.load()

        #expect(model.days.map(\.day) == [.tuesday, .monday])
        #expect(model.days.map(\.expenses) == [[lunch, taxi], [cinema]])
        #expect(model.days.map(\.total) == [Money(minorUnits: 147_000), Money(minorUnits: 210_000)])
    }

    @Test func keepsTheLastListWhenARefreshFails() async throws {
        let lunch = try Expense.stub("Lunch", 85_000, on: .tuesday)
        let isOffline = Mutex(false)
        let model = model(
            StubExpenses { () throws(ExpenseError) in
                if isOffline.withLock({ $0 }) { throw .serverUnreachable }
                return .stub(lunch)
            })
        await model.load()

        isOffline.withLock { $0 = true }
        await model.load()
        #expect(model.list == .stub(lunch))
        #expect(model.failure == .serverUnreachable)

        isOffline.withLock { $0 = false }
        await model.load()
        #expect(model.failure == nil)
    }

    @Test func aFailedRefreshDoesNotClaimThatThereAreNoExpenses() async {
        let isOffline = Mutex(false)
        let model = model(
            StubExpenses { () throws(ExpenseError) in
                if isOffline.withLock({ $0 }) { throw .serverUnreachable }
                return .stub()
            })
        await model.load()
        #expect(model.list == .stub())

        isOffline.withLock { $0 = true }
        await model.load()

        #expect(model.list == nil)
        #expect(model.failure == .serverUnreachable)
    }

    @Test(.timeLimit(.minutes(1))) func tryingAgainAfterAFailedFirstLoadShowsProgress() async {
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        let calls = Mutex(0)
        let model = model(
            StubExpenses { () throws(ExpenseError) in
                let isFirst = calls.withLock { calls in
                    calls += 1
                    return calls == 1
                }
                if isFirst { throw .serverUnreachable }
                arrive.finish()
                for await _ in released {}
                return .stub()
            })
        await model.load()
        #expect(model.failure == .serverUnreachable)
        #expect(model.list == nil)

        async let retry: Void = model.load()
        for await _ in arrived {}
        #expect(model.failure == nil)
        release.finish()
        await retry

        #expect(model.list == .stub())
    }

    @Test(.timeLimit(.minutes(1))) func ignoresAnOldAnswerThatArrivesLast() async throws {
        let lunch = try Expense.stub("Lunch", 85_000, on: .tuesday)
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        let calls = Mutex(0)
        let model = model(
            StubExpenses {
                let isFirst = calls.withLock { calls in
                    calls += 1
                    return calls == 1
                }
                guard isFirst else { return .stub(lunch) }
                arrive.finish()
                for await _ in released {}
                return .stub()
            })

        async let first: Void = model.load()
        for await _ in arrived {}
        await model.load()
        release.finish()
        await first

        #expect(model.list == .stub(lunch))
    }

    @Test func aCancelledRefreshIsNotAFailure() async {
        let model = model(StubExpenses { () throws(ExpenseError) in throw .serverUnreachable })

        let refresh = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            await model.load()
        }
        await refresh.value

        #expect(model.failure == nil)
    }

    @Test func noticesThatANewDayHasStarted() async {
        var today = CalendarDay.monday
        let model = model(StubExpenses()) { today }

        today = .tuesday
        await model.load()

        #expect(model.today == .tuesday)
    }

    @Test func aNewExpenseStartsOnTheCurrentDay() {
        var today = CalendarDay.monday
        let model = model(StubExpenses()) { today }

        today = .tuesday

        #expect(model.newExpense().draft.day == .tuesday)
    }

    @Test func editsTheExpenseThatWasOpened() async throws {
        let lunch = try Expense.stub("Lunch", 85_000, on: .monday)
        let expenses = StubExpenses()

        let form = model(expenses).edit(lunch)

        #expect(form.isEditing)
        #expect(await form.save() == lunch)
    }

    @Test func showsASavedEditOnItsNewDayWhenTheListCannotReload() async throws {
        let lunch = try Expense.stub("Lunch", 85_000, on: .tuesday)
        let taxi = try Expense.stub("Taxi", 62_000, on: .tuesday)
        let isOffline = Mutex(false)
        let model = model(
            StubExpenses { () throws(ExpenseError) in
                if isOffline.withLock({ $0 }) { throw .serverUnreachable }
                return .stub(lunch, taxi)
            })
        await model.load()
        let edited = try Expense(
            id: lunch.id, title: "Late lunch", amount: Money(minorUnits: 90_000), category: .food,
            day: .monday)

        model.openedID = lunch.id
        isOffline.withLock { $0 = true }
        model.show(edited, isNew: false)
        await model.load()

        #expect(model.opened == edited)
        #expect(model.days.map(\.expenses) == [[taxi], [edited]])
        #expect(model.list?.total == Money(minorUnits: 152_000))
    }

    @Test(.timeLimit(.minutes(1))) func anOldAnswerDoesNotHideASavedEdit() async throws {
        let lunch = try Expense.stub("Lunch", 85_000, on: .tuesday)
        let edited = try Expense(
            id: lunch.id, title: "Late lunch", amount: lunch.amount, category: .food, day: lunch.day)
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        let calls = Mutex(0)
        let model = model(
            StubExpenses {
                let isFirst = calls.withLock { calls in
                    calls += 1
                    return calls == 1
                }
                guard !isFirst else { return .stub(lunch) }
                arrive.finish()
                for await _ in released {}
                return .stub(lunch)
            })
        await model.load()
        model.openedID = lunch.id

        async let refresh: Void = model.load()
        for await _ in arrived {}
        model.show(edited, isNew: false)
        release.finish()
        await refresh

        #expect(model.opened == edited)
    }
}
