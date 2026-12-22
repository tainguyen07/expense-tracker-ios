import Domain
import Foundation
import Observation

@MainActor
@Observable
final class ExpenseFormModel: Identifiable {
    var draft: ExpenseDraft {
        didSet { clearProblems(changedFrom: oldValue) }
    }
    private(set) var problems: ExpenseProblems = []
    private(set) var failure: ExpenseError?
    private(set) var isSaving = false

    private let expenseID = UUID()
    private let original: ExpenseDraft
    private let expenses: any ExpenseRepository
    private let currentDay: () -> CalendarDay

    init(expenses: any ExpenseRepository, currentDay: @escaping () -> CalendarDay) {
        self.expenses = expenses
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

    private func clearProblems(changedFrom old: ExpenseDraft) {
        if draft.title != old.title { problems.subtract([.titleMissing, .titleTooLong]) }
        if draft.amount != old.amount { problems.subtract([.amountMissing, .amountTooLarge]) }
        if draft.location != old.location { problems.remove(.locationTooLong) }
        if draft.notes != old.notes { problems.remove(.notesTooLong) }
    }
}
