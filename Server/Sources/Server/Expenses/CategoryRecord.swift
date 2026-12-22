import APIContract
import Domain
import Fluent
import FluentSQLiteDriver
import Vapor

final class CategoryRecord: Model, @unchecked Sendable {
    static let schema = "categories"

    @ID var id: UUID?
    // Built-in categories have no owner.
    @OptionalParent(key: "user_id") var user: User?
    @Field(key: "name") var name: String
    @OptionalField(key: "name_key") var nameKey: String?
    @Field(key: "icon") var icon: String
    @Field(key: "tint") var tint: String
    // An expense deleted before its category can still come back, so the row stays.
    @Timestamp(key: "deleted_at", on: .delete) var deletedAt: Date?

    init() {}

    init(_ category: ExpenseCategory, userID: User.IDValue) {
        id = category.id
        $user.id = userID
        name = category.name
        nameKey = category.nameKey
        icon = category.icon.rawValue
        tint = category.tint.rawValue
    }

    static func owned(
        by userID: User.IDValue, on database: any Database
    ) -> QueryBuilder<CategoryRecord> {
        query(on: database).filter(\.$user.$id == userID)
    }

    static func usable(
        by userID: User.IDValue, on database: any Database
    ) -> QueryBuilder<CategoryRecord> {
        query(on: database).group(.or) { $0.filter(\.$user.$id == userID).filter(\.$user.$id == nil) }
    }

    /// Leaves the category as it is when it is deleted or belongs to someone else.
    func createOrReplace(on database: any Database) async throws {
        try await database.sql().insert(into: Self.schema)
            .fluentModel(self)
            .onConflict(with: ["id"]) { update in
                ["name", "name_key", "icon", "tint"]
                    .reduce(update) { $0.set(excludedValueOf: $1) }
                    .where(SQLColumn("user_id", table: Self.schema), .equal, SQLExcludedColumn("user_id"))
                    .where(SQLColumn("deleted_at", table: Self.schema), .is, SQLLiteral.null)
            }
            .run()
    }

    func response() throws -> CategoryResponse {
        CategoryResponse(id: try requireID(), name: name, icon: icon, tint: tint)
    }
}

extension ExpenseCategory {
    init(_ record: CategoryRecord) throws {
        guard let icon = Icon(rawValue: record.icon), let tint = Tint(rawValue: record.tint) else {
            throw Abort(.internalServerError, reason: "A saved category cannot be read.")
        }
        try self.init(id: try record.requireID(), name: record.name, icon: icon, tint: tint)
    }
}

struct CreateCategories: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(CategoryRecord.schema)
            .id()
            .field("name", .string, .required)
            .field("icon", .string, .required)
            .field("tint", .string, .required)
            .create()
        // CategoryRecord has gained columns that this table gets in a later migration.
        try await ExpenseCategory.builtIn
            .reduce(database.sql().insert(into: CategoryRecord.schema).columns("id", "name", "icon", "tint"))
        {
            $0.values($1.id, $1.name, $1.icon.rawValue, $1.tint.rawValue)
        }
        .run()
    }

    func revert(on database: any Database) async throws {
        try await database.schema(CategoryRecord.schema).delete()
    }
}

struct AddCustomCategories: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.transaction { try await addColumns(on: $0) }
    }

    private func addColumns(on database: any Database) async throws {
        try await database.schema(CategoryRecord.schema)
            .field("user_id", .uuid, .references(User.schema, .id, onDelete: .cascade))
            .update()
        try await database.schema(CategoryRecord.schema).field("name_key", .string).update()
        try await database.schema(CategoryRecord.schema).field("deleted_at", .datetime).update()
        try await database.sql()
            .raw(
                """
                CREATE UNIQUE INDEX category_names ON categories (user_id, name_key)
                WHERE deleted_at IS NULL
                """
            )
            .run()
    }

    func revert(on database: any Database) async throws {
        try await database.sql().drop(index: "category_names").run()
        for column in ["deleted_at", "name_key", "user_id"] {
            try await database.schema(CategoryRecord.schema).deleteField(.string(column)).update()
        }
    }
}

struct AddNameKeysToBuiltInCategories: AsyncMigration {
    func prepare(on database: any Database) async throws {
        for category in ExpenseCategory.builtIn {
            try await CategoryRecord.query(on: database)
                .filter(\.$id == category.id)
                .set(\.$nameKey, to: category.nameKey)
                .update()
        }
    }

    func revert(on database: any Database) async throws {
        try await CategoryRecord.query(on: database)
            .filter(\.$user.$id == nil)
            .set(\.$nameKey, to: nil)
            .update()
    }
}
