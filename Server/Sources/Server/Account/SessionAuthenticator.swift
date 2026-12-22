import Fluent
import Vapor

extension UserSession: Authenticatable {}

struct SessionAuthenticator: AsyncBearerAuthenticator {
    func authenticate(bearer: BearerAuthorization, for request: Request) async throws {
        let session = try await UserSession.query(on: request.db)
            .filter(\.$tokenHash == UserSession.hash(bearer.token))
            .filter(\.$expiresAt > Date())
            .first()
        if let session {
            request.auth.login(session)
        }
    }
}
