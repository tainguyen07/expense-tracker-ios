import SwiftUI
import Testing

@testable import Features

@MainActor
struct ExpenseFormViewTests {
    @Test func closingTheFormReleasesItsModel() async throws {
        let expenses = ExpensesModel(
            expenses: StubExpenses(), places: StubPlaces(), currentDay: { .monday })
        weak var released: ExpenseFormModel?
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))

        do {
            let form = expenses.newExpense()
            released = form
            window.rootViewController = UIHostingController(rootView: ExpenseFormView(model: form))
            window.isHidden = false
            window.layoutIfNeeded()
            await form.findPlace()
        }
        #expect(released != nil)

        window.rootViewController = nil
        for _ in 0..<50 where released != nil { try await Task.sleep(for: .milliseconds(20)) }
        #expect(released == nil)
    }
}
