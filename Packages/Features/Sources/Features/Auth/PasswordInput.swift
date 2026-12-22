import SwiftUI

struct PasswordInput: View {
    enum Field {
        case hidden
        case revealed
    }

    @Binding var password: String
    @Binding var visible: Field
    let focus: FocusState<Field?>.Binding

    var body: some View {
        HStack {
            // iOS offers to save the password as soon as a secure field leaves the screen, so both stay.
            ZStack {
                SecureField("Password", text: $password, prompt: Text(verbatim: ""))
                    // The iOS 26 simulator loses typed characters with .newPassword.
                    .textContentType(.password)
                    .modifier(Visibility(field: .hidden, visible: visible, focus: focus))
                TextField("Password", text: $password, prompt: Text(verbatim: ""))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    // Other keyboard types turn straight quotes and double hyphens into typographic ones.
                    .keyboardType(.asciiCapable)
                    .modifier(Visibility(field: .revealed, visible: visible, focus: focus))
            }
            Button(action: toggle) {
                Image(systemName: visible == .hidden ? "eye" : "eye.slash")
                    .foregroundStyle(Color(.secondaryLabel))
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel(visible == .hidden ? "Show Password" : "Hide Password")
        }
    }

    private func toggle() {
        let wasFocused = focus.wrappedValue != nil
        visible = visible == .hidden ? .revealed : .hidden
        if wasFocused { focus.wrappedValue = visible }
    }
}

private struct Visibility: ViewModifier {
    let field: PasswordInput.Field
    let visible: PasswordInput.Field
    let focus: FocusState<PasswordInput.Field?>.Binding

    func body(content: Content) -> some View {
        content
            .focused(focus, equals: field)
            .opacity(field == visible ? 1 : 0)
            .accessibilityLabel("Password")
            .accessibilityHidden(field != visible)
    }
}
