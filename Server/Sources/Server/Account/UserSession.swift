import APIContract
import Fluent
import Vapor

final class UserSession: Model, @unchecked Sendable {
    static let schema = "sessions"
    static let lifetime: TimeInterval = 30 * 24 * 60 * 60

    @ID var id: UUID?
    @Field(key: "token_hash") var tokenHash: String
    @Field(key: "expires_at") var expiresAt: Date
    @Parent(key: "user_id") var user: User

    init() {}

    init(token: String, userID: User.IDValue, expiresAt: Date) {
        self.tokenHash = Self.hash(token)
        self.$user.id = userID
        self.expiresAt = expiresAt
    }

    static func start(for user: User, on database: any Database) async throws -> SessionResponse {
        let token = [UInt8].random(count: 32).base64
        let session = UserSession(
            token: token,
            userID: try user.requireID(),
            expiresAt: Date(timeIntervalSinceNow: lifetime)
        )
        try await session.create(on: database)
        return SessionResponse(token: token, email: user.email)
    }

    static func hash(_ token: String) -> String {
        SHA256.hash(data: Data(token.utf8)).hex
    }
}

struct CreateUserSessions: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(UserSession.schema)
            .id()
            .field("token_hash", .string, .required)
            .field("expires_at", .datetime, .required)
            .field("user_id", .uuid, .required, .references(User.schema, .id, onDelete: .cascade))
            .unique(on: "token_hash")
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema(UserSession.schema).delete()
    }
}
