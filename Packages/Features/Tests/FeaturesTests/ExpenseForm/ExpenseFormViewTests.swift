import Domain
import SwiftUI
import Testing

@testable import Features

@MainActor
struct ExpenseFormViewTests {
    @Test(arguments: [false, true])
    func closingTheFormReleasesItsModel(isEditing: Bool) async throws {
        let expenses = ExpensesModel(
            expenses: StubExpenses(), places: StubPlaces(), currentDay: { .monday })
        weak var released: ExpenseFormModel?
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))

        do {
            let form =
                try isEditing
                ? expenses.edit(.stub("Lunch", 85_000, on: .monday)) : expenses.newExpense()
            released = form
            window.rootViewController = UIHostingController(
                rootView: ExpenseFormView(
                    model: form, categories: CategoriesModel(categories: StubCategories())
                ) { expenses.show($0, isNew: !form.isEditing) })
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
