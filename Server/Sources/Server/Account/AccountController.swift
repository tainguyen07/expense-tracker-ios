import APIContract
import Domain
import Fluent
import Vapor

struct AccountController: RouteCollection {
    func boot(routes: any RoutesBuilder) {
        routes.post("accounts", use: register)
    }

    @Sendable private func register(_ request: Request) async throws -> Response {
        let credentials = try request.content.decode(CredentialsRequest.self)
        guard let email = EmailAddress(credentials.email) else {
            throw Abort(.unprocessableEntity, reason: "The email address is not valid.")
        }
        guard let password = try? Password(credentials.password) else {
            throw Abort(.unprocessableEntity, reason: "The password is too short or too long.")
        }

        let user = User(email: email, passwordHash: try await request.password.async.hash(password.rawValue))
        do {
            let session = try await request.db.transaction { database in
                try await user.create(on: database)
                return try await UserSession.start(for: user, on: database)
            }
            return try await session.encodeResponse(status: .created, for: request)
        } catch let error as any DatabaseError where error.isConstraintFailure {
            throw Abort(.conflict, reason: "An account with this email already exists.")
        }
    }
}
