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

    @Test func rotatingThePhoneKeepsTheAmountBeingTyped() throws {
        let form = ExpensesModel(
            expenses: StubExpenses(), places: StubPlaces(), currentDay: { .monday }
        ).newExpense()
        form.draft.amount = Money(minorUnits: 85_000)
        let screen = UIHostingController(
            rootView: ExpenseFormView(
                model: form, categories: CategoriesModel(categories: StubCategories())
            ) { _ in })
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = screen
        window.isHidden = false
        window.layoutIfNeeded()
        let field = try #require(screen.view.amountField)

        screen.traitOverrides.verticalSizeClass = .compact
        window.frame = CGRect(x: 0, y: 0, width: 844, height: 390)
        window.layoutIfNeeded()

        #expect(screen.view.amountField === field)
        #expect(field.text == "85.000")
    }
}

extension UIView {
    fileprivate var amountField: UITextField? {
        if let field = self as? UITextField, field.placeholder == "0" { return field }
        return subviews.lazy.compactMap(\.amountField).first
    }
}
