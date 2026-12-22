public struct Account: Equatable, Sendable {
    public let email: EmailAddress

    public init(email: EmailAddress) {
        self.email = email
    }
}
