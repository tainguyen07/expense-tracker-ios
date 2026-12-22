import Fluent
import FluentSQLiteDriver
import Vapor

func configure(_ app: Application, database: SQLiteConfiguration, hashingCost: Int = 12) async throws {
    app.databases.use(.sqlite(database), as: .sqlite)
    app.passwords.use(.bcrypt(cost: hashingCost))
    app.migrations.add(CreateUsers(), CreateUserSessions())
    try await app.autoMigrate()

    app.get("health") { _ in HTTPStatus.ok }
    try app.register(collection: AccountController())
    try app.register(collection: SessionController(decoyHash: await app.password.async.hash("")))
}
