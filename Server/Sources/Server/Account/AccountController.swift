import APIContract
import Domain
import Fluent
import Vapor

extension CredentialsRequest: @retroactive Content {}

struct AccountController: RouteCollection {
    func boot(routes: any RoutesBuilder) {
        routes.post("accounts", use: register)
    }

    @Sendable private func register(_ request: Request) async throws -> HTTPStatus {
        let credentials = try request.content.decode(CredentialsRequest.self)
        guard let email = EmailAddress(credentials.email) else {
            throw Abort(.unprocessableEntity, reason: "The email address is not valid.")
        }
        guard let password = try? Password(credentials.password) else {
            throw Abort(.unprocessableEntity, reason: "The password is too short or too long.")
        }

        let hash = try await request.password.async.hash(password.rawValue)
        do {
            try await User(email: email, passwordHash: hash).create(on: request.db)
        } catch let error as any DatabaseError where error.isConstraintFailure {
            throw Abort(.conflict, reason: "An account with this email already exists.")
        }
        return .created
    }
}
