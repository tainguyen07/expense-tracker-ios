import Domain
import Observation

@MainActor
@Observable
final class AuthModel {
    enum Mode {
        case signUp
        case signIn
    }

    var email = "" {
        didSet {
            guard email != oldValue else { return }
            emailIsInvalid = false
            failure = nil
        }
    }
    var password = "" {
        didSet {
            guard password != oldValue else { return }
            passwordProblem = nil
            failure = nil
        }
    }
    private(set) var mode: Mode
    private(set) var emailIsInvalid = false
    private(set) var passwordProblem: Password.Problem?
    private(set) var failure: AccountError?
    private(set) var isSubmitting = false

    private let accounts: any AccountRepository

    init(mode: Mode, accounts: any AccountRepository) {
        self.mode = mode
        self.accounts = accounts
    }

    var canSubmit: Bool {
        !email.isEmpty && !password.isEmpty && !isSubmitting
    }

    func switchMode() {
        mode = mode == .signUp ? .signIn : .signUp
        emailIsInvalid = false
        passwordProblem = nil
        failure = nil
    }

    func submit() async {
        guard !isSubmitting else { return }
        failure = nil
        let address = EmailAddress(email)
        emailIsInvalid = address == nil

        switch mode {
        case .signUp:
            let newPassword = checkPassword()
            guard let address, let newPassword else { return }
            await send { () async throws(AccountError) in
                try await accounts.register(email: address, password: newPassword)
            }
        case .signIn:
            guard let address, !password.isEmpty else { return }
            await send { () async throws(AccountError) in
                try await accounts.signIn(email: address, password: password)
            }
        }
    }

    private func checkPassword() -> Password? {
        do {
            return try Password(password)
        } catch {
            passwordProblem = error
            return nil
        }
    }

    private func send(_ request: () async throws(AccountError) -> Void) async {
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            try await request()
        } catch {
            failure = error
        }
    }
}
