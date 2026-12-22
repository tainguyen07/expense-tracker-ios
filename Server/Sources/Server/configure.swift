import Fluent
import FluentSQLiteDriver
import Vapor

func configure(_ app: Application, database: SQLiteConfiguration, hashingCost: Int = 12) async throws {
    app.databases.use(.sqlite(database), as: .sqlite)
    app.passwords.use(.bcrypt(cost: hashingCost))
    app.migrations.add(CreateUsers())
    try await app.autoMigrate()

    app.get("health") { _ in HTTPStatus.ok }
    try app.register(collection: AccountController())
}
