import Domain
import SwiftUI
import Testing

@testable import Features

@MainActor
struct AmountTextFieldTests {
    @Test func groupsEveryDigitBeforeTheNextOneArrives() {
        var amount = Money.zero
        let field = UITextField()
        let coordinator = AmountTextField.Coordinator(
            amount: Binding(get: { amount }, set: { amount = $0 }))

        for digit in "210000" {
            let end = NSRange(location: field.text?.count ?? 0, length: 0)
            #expect(
                !coordinator.textField(field, shouldChangeCharactersIn: end, replacementString: "\(digit)"))
        }

        #expect(field.text == "210.000")
        #expect(amount == Money(minorUnits: 210_000))
    }

    @Test func aLetterTypedOverTheAmountChangesNothing() {
        var amount = Money(minorUnits: 85_000)
        let field = UITextField()
        field.text = "85.000"
        let coordinator = AmountTextField.Coordinator(
            amount: Binding(get: { amount }, set: { amount = $0 }))

        let everything = NSRange(location: 0, length: 6)
        #expect(!coordinator.textField(field, shouldChangeCharactersIn: everything, replacementString: "k"))

        #expect(field.text == "85.000")
        #expect(amount == Money(minorUnits: 85_000))
    }

    @Test func theKeyboardShowsTheDigitsTheFieldAccepts() throws {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        let host = UIHostingController(rootView: AmountTextField(amount: .constant(.zero), fontSize: 52))
        window.rootViewController = host
        window.isHidden = false
        host.view.layoutIfNeeded()

        let field = try #require(host.view.firstTextField)
        #expect(field.keyboardType == .asciiCapableNumberPad)
    }
}

extension UIView {
    fileprivate var firstTextField: UITextField? {
        self as? UITextField ?? subviews.lazy.compactMap(\.firstTextField).first
    }
}
