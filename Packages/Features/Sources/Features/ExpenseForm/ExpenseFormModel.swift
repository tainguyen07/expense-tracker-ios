import Domain
import Foundation
import Observation

@MainActor
@Observable
final class ExpenseFormModel: Identifiable {
    var draft: ExpenseDraft {
        didSet { clearMessages(changedFrom: oldValue) }
    }
    private(set) var problems: ExpenseProblems = []
    private(set) var failure: ExpenseError?
    private(set) var isSaving = false
    private(set) var isFindingPlace = false
    private(set) var placeFailure: PlaceError?

    private let expenseID = UUID()
    private let original: ExpenseDraft
    private let expenses: any ExpenseRepository
    private let places: any PlaceFinder
    private let currentDay: () -> CalendarDay

    init(
        expenses: any ExpenseRepository, places: any PlaceFinder,
        currentDay: @escaping () -> CalendarDay
    ) {
        self.expenses = expenses
        self.places = places
        self.currentDay = currentDay
        original = ExpenseDraft(day: currentDay())
        draft = original
    }

    var today: CalendarDay { currentDay() }
    var hasChanges: Bool { draft != original }

    func save() async -> Bool {
        guard !isSaving else { return false }
        failure = nil
        let expense: Expense
        do {
            expense = try draft.expense(id: expenseID)
        } catch {
            problems = error
            return false
        }

        isSaving = true
        defer { isSaving = false }
        do {
            try await expenses.save(expense)
            return true
        } catch {
            failure = error
            return false
        }
    }

    func findPlace() async {
        guard !isFindingPlace else { return }
        isFindingPlace = true
        placeFailure = nil
        defer { isFindingPlace = false }
        let typed = draft.location
        do {
            let place = try await places.currentPlace()
            if draft.location == typed { draft.location = place }
        } catch {
            placeFailure = error
        }
    }

    private func clearMessages(changedFrom old: ExpenseDraft) {
        if draft.title != old.title { problems.subtract([.titleMissing, .titleTooLong]) }
        if draft.amount != old.amount { problems.subtract([.amountMissing, .amountTooLarge]) }
        if draft.location != old.location {
            problems.remove(.locationTooLong)
            placeFailure = nil
        }
        if draft.notes != old.notes { problems.remove(.notesTooLong) }
    }
}
