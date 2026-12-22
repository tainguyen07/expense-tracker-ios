import Domain
import Foundation
import Synchronization
import Testing

@testable import Features

@MainActor
struct DeleteExpenseTests {
    private let lunch: Expense
    private let taxi: Expense
    private let cinema: Expense

    init() throws {
        lunch = try .stub("Lunch", 85_000, on: .tuesday)
        taxi = try .stub("Taxi", 62_000, on: .tuesday)
        cinema = try .stub("Cinema", 210_000, on: .monday)
    }

    private func loadedModel(_ server: FakeServer) async -> ExpensesModel {
        let model = ExpensesModel(expenses: server, places: StubPlaces(), currentDay: { .tuesday })
        await model.load()
        return model
    }

    @Test func removesTheExpenseFromTheListAndTheTotals() async {
        let model = await loadedModel(FakeServer(lunch, taxi, cinema))

        await model.delete(taxi)

        #expect(model.list == .stub(lunch, cinema))
        #expect(model.days.map(\.total) == [Money(minorUnits: 85_000), Money(minorUnits: 210_000)])
        #expect(model.deleted == taxi)
        #expect(model.failedChange == nil)
    }

    @Test func undoPutsTheExpenseBack() async {
        let server = FakeServer(lunch, taxi, cinema)
        let model = await loadedModel(server)
        await model.delete(taxi)

        await model.undoDelete()

        #expect(model.list == .stub(lunch, taxi, cinema))
        #expect(model.deleted == nil)
    }

    @Test(.timeLimit(.minutes(1))) func hidesTheExpenseBeforeTheServerAnswers() async {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        server.beforeDelete = {
            arrive.finish()
            for await _ in released {}
        }

        async let deletion: Void = model.delete(taxi)
        for await _ in arrived {}
        #expect(model.list == .stub(lunch))
        #expect(model.deleted == nil)

        await model.load()
        #expect(model.list == .stub(lunch))

        release.finish()
        await deletion
        #expect(model.list == .stub(lunch))
        #expect(model.deleted == taxi)
    }

    @Test func aFailedDeleteBringsTheExpenseBackAndCanBeTriedAgain() async throws {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        server.failure = .serverUnreachable

        await model.delete(taxi)

        #expect(model.list == .stub(lunch, taxi))
        #expect(model.deleted == nil)
        let failed = try #require(model.failedChange)
        #expect(failed == .delete(taxi, .serverUnreachable))

        server.failure = nil
        await model.retry(failed)

        #expect(model.failedChange == nil)
        #expect(model.list == .stub(lunch))
        #expect(model.deleted == taxi)
    }

    @Test func aFailedDeleteWaitsUntilTheOpenFormIsClosed() async {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        model.form = model.newExpense()

        server.failure = .serverUnreachable
        await model.delete(lunch)

        #expect(model.failureToShow == nil)
        model.form = nil
        #expect(model.failureToShow == .delete(lunch, .serverUnreachable))
    }

    @Test func aFailedDeleteWaitsUntilTheAccountIsClosed() async {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        model.isShowingAccount = true

        server.failure = .serverUnreachable
        await model.delete(lunch)

        #expect(model.failureToShow == nil)
        model.isShowingAccount = false
        #expect(model.failureToShow == .delete(lunch, .serverUnreachable))
    }

    @Test func aFailedUndoStillOffersUndo() async throws {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        await model.delete(taxi)
        server.failure = .serverUnreachable

        await model.undoDelete()

        #expect(model.list == .stub(lunch))
        #expect(model.deleted == taxi)
        let failed = try #require(model.failedChange)
        #expect(failed == .undo(taxi, .serverUnreachable))

        server.failure = nil
        await model.retry(failed)

        #expect(model.failedChange == nil)
        #expect(model.list == .stub(lunch, taxi))
        #expect(model.deleted == nil)
    }

    @Test func offersToUndoOnlyTheLastDelete() async {
        let model = await loadedModel(FakeServer(lunch, taxi, cinema))

        await model.delete(lunch)
        await model.delete(taxi)
        #expect(model.deleted == taxi)

        await model.undoDelete()
        #expect(model.list == .stub(taxi, cinema))
    }

    @Test(.timeLimit(.minutes(1))) func aSlowOldDeleteDoesNotTakeOverUndo() async {
        let server = FakeServer(lunch, taxi, cinema)
        let model = await loadedModel(server)
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        server.beforeDelete = {
            arrive.finish()
            for await _ in released {}
        }

        async let slow: Void = model.delete(lunch)
        for await _ in arrived {}
        server.beforeDelete = {}
        await model.delete(taxi)
        release.finish()
        await slow

        #expect(model.list == .stub(cinema))
        #expect(model.deleted == taxi)
    }

    @Test(.timeLimit(.minutes(1))) func aSlowUndoThatFailsDoesNotTakeOverUndo() async {
        let server = FakeServer(lunch, taxi, cinema)
        let model = await loadedModel(server)
        await model.delete(lunch)
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        server.beforeSave = {
            arrive.finish()
            for await _ in released {}
        }

        async let undo: Void = model.undoDelete()
        for await _ in arrived {}
        await model.delete(taxi)
        server.failure = .serverUnreachable
        release.finish()
        await undo

        #expect(model.failedChange == .undo(lunch, .serverUnreachable))
        #expect(model.deleted == taxi)
    }

    @Test func aDeleteWhoseAnswerWasLostIsHarmlessToRepeat() async throws {
        let server = FakeServer(lunch, taxi)
        let model = await loadedModel(server)
        server.losesTheNextAnswer = true
        await model.delete(taxi)
        let failed = try #require(model.failedChange)

        await model.load()
        #expect(model.list == .stub(lunch))

        await model.retry(failed)
        #expect(model.list == .stub(lunch))
        #expect(model.deleted == taxi)

        await model.undoDelete()
        #expect(model.list == .stub(lunch, taxi))
    }

    @Test func deletingTheLastExpenseLeavesAnEmptyList() async {
        let model = await loadedModel(FakeServer(lunch))

        await model.delete(lunch)

        #expect(model.list == .stub())
        #expect(model.failure == nil)
    }
}

private final class FakeServer: ExpenseRepository {
    private struct State {
        var expenses: [Expense]
        var hidden: Set<Expense.ID> = []
        var failure: ExpenseError?
        var losesTheNextAnswer = false
        var beforeDelete: @Sendable () async -> Void = {}
        var beforeSave: @Sendable () async -> Void = {}
    }

    private let state: Mutex<State>

    init(_ expenses: Expense...) {
        state = Mutex(State(expenses: expenses))
    }

    var failure: ExpenseError? {
        get { state.withLock { $0.failure } }
        set { state.withLock { $0.failure = newValue } }
    }

    var beforeDelete: @Sendable () async -> Void {
        get { state.withLock { $0.beforeDelete } }
        set { state.withLock { $0.beforeDelete = newValue } }
    }

    var beforeSave: @Sendable () async -> Void {
        get { state.withLock { $0.beforeSave } }
        set { state.withLock { $0.beforeSave = newValue } }
    }

    var losesTheNextAnswer: Bool {
        get { state.withLock { $0.losesTheNextAnswer } }
        set { state.withLock { $0.losesTheNextAnswer = newValue } }
    }

    func list() async throws(ExpenseError) -> ExpenseList {
        if let failure { throw failure }
        let visible = state.withLock { state in
            state.expenses.filter { !state.hidden.contains($0.id) }
        }
        return ExpenseList(
            expenses: visible, total: visible.map(\.amount).reduce(.zero, +), count: visible.count)
    }

    func save(_ expense: Expense) async throws(ExpenseError) {
        await beforeSave()
        if let failure { throw failure }
        state.withLock { state in
            state.hidden.remove(expense.id)
            state.expenses = state.expenses.map { $0.id == expense.id ? expense : $0 }
        }
    }

    func delete(_ id: Expense.ID) async throws(ExpenseError) {
        await beforeDelete()
        if let failure { throw failure }
        state.withLock { _ = $0.hidden.insert(id) }
        if losesTheNextAnswer {
            losesTheNextAnswer = false
            throw .serverUnreachable
        }
    }
}
