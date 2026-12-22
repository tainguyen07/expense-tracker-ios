public protocol AccountRepository: Sendable {
    /// The signed-in account now and after every change. `nil` means nobody is signed in.
    func accounts() async -> AsyncStream<Account?>

    func register(email: EmailAddress, password: Password) async throws(AccountError)
    func signIn(email: EmailAddress, password: String) async throws(AccountError)
    func signOut() async

    /// Ends the session here if the server no longer accepts it.
    func checkSession() async
}

public enum AccountError: Error {
    case emailTaken
    case wrongCredentials
    case serverUnreachable
    case unexpectedResponse
}
