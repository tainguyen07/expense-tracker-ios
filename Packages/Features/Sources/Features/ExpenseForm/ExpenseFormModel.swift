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

    let isEditing: Bool

    private let expenseID: Expense.ID
    private let original: ExpenseDraft
    private let expenses: any ExpenseRepository
    private let places: any PlaceFinder
    private let currentDay: () -> CalendarDay

    init(
        editing expense: Expense? = nil, expenses: any ExpenseRepository, places: any PlaceFinder,
        currentDay: @escaping () -> CalendarDay
    ) {
        self.expenses = expenses
        self.places = places
        self.currentDay = currentDay
        isEditing = expense != nil
        expenseID = expense?.id ?? UUID()
        original = expense.map(ExpenseDraft.init) ?? ExpenseDraft(day: currentDay())
        draft = original
    }

    var today: CalendarDay { currentDay() }
    var latestDay: CalendarDay { max(today, original.day) }
    var hasChanges: Bool { draft != original }

    func save() async -> Expense? {
        guard !isSaving else { return nil }
        failure = nil
        let expense: Expense
        do {
            expense = try draft.expense(id: expenseID)
        } catch {
            problems = error
            return nil
        }

        isSaving = true
        defer { isSaving = false }
        do {
            try await expenses.save(expense)
            return expense
        } catch {
            failure = error
            return nil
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
