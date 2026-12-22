import Domain
import Foundation
import Synchronization
import Testing

@testable import Features

@MainActor
struct ExpenseFormModelTests {
    private func model(
        _ expenses: StubExpenses = StubExpenses(), places: StubPlaces = StubPlaces(),
        today: @escaping () -> CalendarDay = { .tuesday }
    ) -> ExpenseFormModel {
        ExpenseFormModel(expenses: expenses, places: places, currentDay: today)
    }

    private func filledModel(_ expenses: StubExpenses) -> ExpenseFormModel {
        let model = model(expenses)
        model.draft.title = " Lunch "
        model.draft.amount = Money(minorUnits: 85_000)
        model.draft.category = .health
        model.draft.day = .monday
        model.draft.location = "District 1"
        model.draft.notes = "With Linh"
        return model
    }

    @Test func savesWhatWasTyped() async throws {
        let expenses = StubExpenses()

        let saved = try #require(await filledModel(expenses).save())

        #expect(expenses.saved == [saved])
        #expect(saved.title == "Lunch")
        #expect(saved.amount == Money(minorUnits: 85_000))
        #expect(saved.category == .health)
        #expect(saved.day == .monday)
        #expect(saved.location == "District 1")
        #expect(saved.notes == "With Linh")
    }

    @Test func startsWithTodayAndNoChanges() {
        let model = model()

        #expect(model.draft.day == .tuesday)
        #expect(!model.hasChanges)

        model.draft.title = "L"
        #expect(model.hasChanges)
    }

    @Test func anExpenseDatedAheadOfTodayKeepsItsDay() throws {
        let dinner = try Expense.stub("Dinner", 300_000, on: .tuesday)
        let model = ExpenseFormModel(
            editing: dinner, expenses: StubExpenses(), places: StubPlaces(), currentDay: { .monday })

        #expect(model.latestDay == .tuesday)
        #expect(self.model(today: { .monday }).latestDay == .monday)
    }

    @Test func editingStartsWithTheExpenseAndSavesItUnderTheSameID() async throws {
        let expenses = StubExpenses()
        let taxi = try Expense(
            id: UUID(), title: "Taxi", amount: Money(minorUnits: 62_000), category: .transportation,
            day: .monday, location: "Airport", notes: "Receipt in the bag")
        let model = ExpenseFormModel(
            editing: taxi, expenses: expenses, places: StubPlaces(), currentDay: { .tuesday })
        #expect(!model.hasChanges)

        model.draft.amount = Money(minorUnits: 65_000)
        #expect(model.hasChanges)
        let saved = await model.save()

        let changed = try Expense(
            id: taxi.id, title: "Taxi", amount: Money(minorUnits: 65_000), category: .transportation,
            day: .monday, location: "Airport", notes: "Receipt in the bag")
        #expect(saved == changed)
        #expect(expenses.saved == [changed])
    }

    @Test func aFormLeftOpenOvernightKeepsItsDayAndKnowsTheNewOne() {
        var today = CalendarDay.monday
        let model = model { today }

        today = .tuesday

        #expect(model.today == .tuesday)
        #expect(model.draft.day == .monday)
        #expect(!model.hasChanges)
    }

    @Test func showsEveryProblemAtOnceAndSendsNothing() async {
        let expenses = StubExpenses()
        let model = model(expenses)

        #expect(await model.save() == nil)

        #expect(model.problems == [.titleMissing, .amountMissing])
        #expect(expenses.saved.isEmpty)
    }

    @Test func clearsOnlyTheProblemOfTheFieldThatChanged() async {
        let model = model()
        model.draft.location = String(repeating: "a", count: 101)
        model.draft.notes = String(repeating: "a", count: 1_001)
        await _ = model.save()
        #expect(model.problems == [.titleMissing, .amountMissing, .locationTooLong, .notesTooLong])

        model.draft.title = "Lunch"
        #expect(model.problems == [.amountMissing, .locationTooLong, .notesTooLong])
        model.draft.amount = Money(minorUnits: 1)
        #expect(model.problems == [.locationTooLong, .notesTooLong])
        model.draft.location = ""
        #expect(model.problems == [.notesTooLong])
        model.draft.notes = ""
        #expect(model.problems == [])
    }

    @Test func tryingAgainSendsTheSameExpense() async {
        let isOffline = Mutex(true)
        let expenses = StubExpenses { () throws(ExpenseError) in
            if isOffline.withLock({ $0 }) { throw .serverUnreachable }
            return .stub()
        }
        let model = filledModel(expenses)

        #expect(await model.save() == nil)
        #expect(model.failure == .serverUnreachable)
        #expect(model.draft.title == " Lunch ")

        isOffline.withLock { $0 = false }
        #expect(await model.save() != nil)
        #expect(model.failure == nil)
        #expect(expenses.saved.count == 2)
        #expect(expenses.saved.first == expenses.saved.last)
    }

    @Test func aProblemReplacesTheFailureOfTheLastTry() async {
        let model = filledModel(StubExpenses { () throws(ExpenseError) in throw .serverUnreachable })
        await _ = model.save()

        model.draft.title = ""
        await _ = model.save()

        #expect(model.problems == .titleMissing)
        #expect(model.failure == nil)
    }

    @Test(.timeLimit(.minutes(1))) func sendsOneRequestWhenSaveIsTappedTwice() async {
        let (answered, answer) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        let expenses = StubExpenses {
            arrive.finish()
            for await _ in answered {}
            return .stub()
        }
        let model = filledModel(expenses)

        async let first = model.save()
        for await _ in arrived {}
        #expect(model.isSaving)
        #expect(await model.save() == nil)
        answer.finish()

        #expect(await first != nil)
        #expect(expenses.saved.count == 1)
        #expect(!model.isSaving)
    }

    @Test func fillsInTheCurrentPlace() async {
        let model = model()

        await model.findPlace()

        #expect(model.draft.location == "Bến Thành, District 1")
        #expect(!model.isFindingPlace)
    }

    @Test func aFailedSearchKeepsTheLocationAndTheNextOneClearsTheFailure() async {
        let isAllowed = Mutex(false)
        let model = model(
            places: StubPlaces { () throws(PlaceError) in
                guard isAllowed.withLock({ $0 }) else { throw .notAllowed }
                return "Bến Thành"
            })
        model.draft.location = "Home"

        await model.findPlace()
        #expect(model.placeFailure == .notAllowed)
        #expect(model.draft.location == "Home")

        isAllowed.withLock { $0 = true }
        await model.findPlace()
        #expect(model.placeFailure == nil)
        #expect(model.draft.location == "Bến Thành")
    }

    @Test func typingAPlaceClearsTheFailedSearch() async {
        let model = model(places: StubPlaces { () throws(PlaceError) in throw .notFound })
        await model.findPlace()

        model.draft.title = "Lunch"
        #expect(model.placeFailure == .notFound)

        model.draft.location = "H"
        #expect(model.placeFailure == nil)
    }

    @Test(.timeLimit(.minutes(1))) func keepsWhatWasTypedDuringTheSearch() async {
        let (answered, answer) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        let model = model(
            places: StubPlaces {
                arrive.finish()
                for await _ in answered {}
                return "Bến Thành"
            })

        async let search: Void = model.findPlace()
        for await _ in arrived {}
        #expect(model.isFindingPlace)
        model.draft.location = "Home"
        answer.finish()
        await search

        #expect(model.draft.location == "Home")
    }
}
