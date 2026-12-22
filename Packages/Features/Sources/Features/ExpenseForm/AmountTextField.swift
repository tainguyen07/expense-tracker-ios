import Domain
import SwiftUI

/// A SwiftUI text field shows a corrected binding one update late and loses a digit typed in between.
/// UIKit asks before every change, so the digits are grouped before the next one arrives.
struct AmountTextField: UIViewRepresentable {
    @Binding var amount: Money
    let fontSize: CGFloat

    func makeCoordinator() -> Coordinator {
        Coordinator(amount: $amount)
    }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        field.placeholder = "0"
        field.accessibilityLabel = String(localized: "Amount in đồng")
        field.keyboardType = .asciiCapableNumberPad
        field.textAlignment = .center
        field.adjustsFontSizeToFitWidth = true
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.amount = $amount
        field.font = .systemFont(ofSize: fontSize, weight: .bold)
        field.minimumFontSize = fontSize * 0.3
        if field.text != amount.inputText { field.text = amount.inputText }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView field: UITextField, context: Context) -> CGSize? {
        let ideal = field.intrinsicContentSize
        return CGSize(width: min(ideal.width, proposal.width ?? ideal.width), height: ideal.height)
    }

    @MainActor
    final class Coordinator: NSObject, UITextFieldDelegate {
        var amount: Binding<Money>

        init(amount: Binding<Money>) {
            self.amount = amount
        }

        func textField(
            _ field: UITextField, shouldChangeCharactersIn range: NSRange, replacementString typed: String
        ) -> Bool {
            guard typed.isEmpty || typed.contains(where: { $0.isASCII && $0.isNumber }) else { return false }
            let input = AmountInput(changing: field.text ?? "", in: range, to: typed)
            field.text = input.text
            if let caret = field.position(from: field.beginningOfDocument, offset: input.caret) {
                field.selectedTextRange = field.textRange(from: caret, to: caret)
            }
            amount.wrappedValue = input.amount
            return false
        }
    }
}
