import APIContract
import Domain
import Fluent
import Vapor

struct SessionController: RouteCollection {
    /// Checked when the email is unknown, so the response time does not reveal who has an account.
    let decoyHash: String

    func boot(routes: any RoutesBuilder) {
        routes.post("sessions", use: signIn)

        let current = routes.grouped(SessionAuthenticator(), UserSession.guardMiddleware())
            .grouped("sessions", "current")
        current.get { _ in HTTPStatus.ok }
        current.delete(use: signOut)
    }

    @Sendable private func signIn(_ request: Request) async throws -> Response {
        let credentials = try request.content.decode(CredentialsRequest.self)
        let user = try await User.query(on: request.db)
            .filter(\.$email == EmailAddress(credentials.email)?.rawValue ?? credentials.email)
            .first()
        let isCorrect = try await request.password.async
            .verify(credentials.password, created: user?.passwordHash ?? decoyHash)
        guard let user, isCorrect else {
            throw Abort(.unauthorized, reason: "Email or password is incorrect.")
        }
        return try await UserSession.start(for: user, on: request.db)
            .encodeResponse(status: .created, for: request)
    }

    @Sendable private func signOut(_ request: Request) async throws -> HTTPStatus {
        try await request.auth.require(UserSession.self).delete(on: request.db)
        return .noContent
    }
}
