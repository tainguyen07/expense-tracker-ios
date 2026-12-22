import Domain
import SwiftUI

struct AuthView: View {
    @State private var model: AuthModel
    @FocusState private var emailIsFocused: Bool
    @FocusState private var passwordFocus: PasswordInput.Field?
    @State private var visiblePassword = PasswordInput.Field.hidden

    private let sessionEnded: Bool
    private let explore: () -> Void

    init(
        mode: AuthModel.Mode, sessionEnded: Bool = false, accounts: any AccountRepository,
        explore: @escaping () -> Void
    ) {
        self.explore = explore
        self.sessionEnded = sessionEnded
        _model = State(initialValue: AuthModel(mode: mode, accounts: accounts))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                AuthHeader(title: model.mode.title, subtitle: subtitle)
                if let failure = model.failure {
                    FailureBanner(message: failure.message) {
                        if failure == .emailTaken {
                            Button("Sign In Instead", action: model.switchMode)
                        }
                    }
                }
                emailField
                passwordField
                submitButton
                modeSwitch
                exploreButton
            }
            .frame(maxWidth: 440)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background { Color(.systemGroupedBackground).ignoresSafeArea() }
    }

    private var subtitle: LocalizedStringKey {
        sessionEnded && model.mode == .signIn
            ? "Your session has ended. Sign in again." : model.mode.subtitle
    }

    private var emailField: some View {
        FormField(
            label: "Email",
            problem: model.emailIsInvalid ? "Enter a complete email address" : nil,
            select: { emailIsFocused = true }
        ) {
            TextField("Email", text: $model.email, prompt: Text(verbatim: "you@example.com"))
                .accessibilityLabel("Email")
                .textContentType(.username)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.next)
                .focused($emailIsFocused)
                .onSubmit(selectPassword)
        }
    }

    private var passwordField: some View {
        FormField(label: "Password", problem: model.passwordProblem?.message, select: selectPassword) {
            PasswordInput(password: $model.password, visible: $visiblePassword, focus: $passwordFocus)
                .submitLabel(.go)
                .onSubmit(submit)
        }
    }

    private var submitButton: some View {
        Button(action: submit) {
            Text(model.mode.action)
                .fontWeight(.semibold)
                .foregroundStyle(model.canSubmit ? Color(.onAccent) : .secondary)
                .opacity(model.isSubmitting ? 0 : 1)
                .overlay { if model.isSubmitting { ProgressView() } }
                .frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.roundedRectangle(radius: 14))
        .disabled(!model.canSubmit)
        .padding(.top, 4)
    }

    private var modeSwitch: some View {
        HStack(spacing: 4) {
            Text(model.mode.question).foregroundStyle(.secondary)
            Button(action: model.switchMode) {
                Text(model.mode.alternative)
                    .fontWeight(.semibold)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity)
        .disabled(model.isSubmitting)
    }

    private var exploreButton: some View {
        Button(action: explore) {
            Text("Explore Sample Data")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
        }
        .disabled(model.isSubmitting)
    }

    private func selectPassword() {
        passwordFocus = visiblePassword
    }

    private func submit() {
        emailIsFocused = false
        passwordFocus = nil
        Task {
            await model.submit()
            if model.emailIsInvalid {
                emailIsFocused = true
            } else if model.passwordProblem != nil || model.password.isEmpty {
                selectPassword()
            }
        }
    }
}

extension AuthModel.Mode {
    fileprivate var title: LocalizedStringKey {
        self == .signUp ? "Create your account" : "Welcome back"
    }

    fileprivate var subtitle: LocalizedStringKey {
        self == .signUp ? "Your expenses stay private to you." : "Sign in to see your expenses."
    }

    fileprivate var action: LocalizedStringKey {
        self == .signUp ? "Create Account" : "Sign In"
    }

    fileprivate var question: LocalizedStringKey {
        self == .signUp ? "Have an account?" : "New here?"
    }

    fileprivate var alternative: LocalizedStringKey {
        self == .signUp ? "Sign In" : "Create an account"
    }
}

extension Password.Problem {
    fileprivate var message: LocalizedStringKey {
        switch self {
        case .tooShort: "Use at least 8 characters"
        case .tooLong: "This password is too long. Use a shorter one"
        }
    }
}

extension AccountError {
    fileprivate var message: LocalizedStringResource {
        switch self {
        case .emailTaken: "This email already has an account."
        case .wrongCredentials: "Email or password is incorrect."
        case .serverUnreachable: "Can’t reach the server. Check your connection and try again."
        case .unexpectedResponse: "Something went wrong on the server. Try again in a moment."
        }
    }
}
