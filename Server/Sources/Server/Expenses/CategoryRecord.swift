import APIContract
import Domain
import Fluent
import Vapor

final class CategoryRecord: Model, @unchecked Sendable {
    static let schema = "categories"

    @ID var id: UUID?
    @Field(key: "name") var name: String
    @Field(key: "icon") var icon: String
    @Field(key: "tint") var tint: String

    init() {}

    init(_ category: ExpenseCategory) {
        id = category.id
        name = category.name
        icon = category.icon.rawValue
        tint = category.tint.rawValue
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
        self.init(id: try record.requireID(), name: record.name, icon: icon, tint: tint)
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
        try await ExpenseCategory.builtIn.map(CategoryRecord.init).create(on: database)
    }

    func revert(on database: any Database) async throws {
        try await database.schema(CategoryRecord.schema).delete()
    }
}
