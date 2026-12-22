import Domain
import Synchronization

final class StubAccounts: AccountRepository {
    enum Call: Equatable {
        case register(email: String, password: String)
        case signIn(email: String, password: String)
    }

    private let history: Mutex<[Account?]>
    private let answer: @Sendable () async -> AccountError?
    private let received = Mutex<[Call]>([])

    init(history: [Account?] = [], answer: @escaping @Sendable () async -> AccountError? = { nil }) {
        self.history = Mutex(history)
        self.answer = answer
    }

    var calls: [Call] {
        received.withLock { $0 }
    }

    func accounts() -> AsyncStream<Account?> {
        AsyncStream { continuation in
            history.withLock { $0 }.forEach { continuation.yield($0) }
            continuation.finish()
        }
    }

    func register(email: EmailAddress, password: Password) async throws(AccountError) {
        try await record(.register(email: email.rawValue, password: password.rawValue))
    }

    func signIn(email: EmailAddress, password: String) async throws(AccountError) {
        try await record(.signIn(email: email.rawValue, password: password))
    }

    func signOut() async { history.withLock { $0 = [nil] } }
    func checkSession() async {}

    private func record(_ call: Call) async throws(AccountError) {
        received.withLock { $0.append(call) }
        if let error = await answer() { throw error }
    }
}
