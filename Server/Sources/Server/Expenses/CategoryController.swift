import APIContract
import Domain
import Fluent
import FluentSQLiteDriver
import Vapor

struct CategoryController: RouteCollection {
    func boot(routes: any RoutesBuilder) {
        let categories = routes.grouped(SessionAuthenticator(), UserSession.guardMiddleware())
            .grouped("categories")
        categories.get(use: list)
        categories.put(":id", use: save)
        categories.delete(":id", use: delete)
    }

    @Sendable private func list(_ request: Request) async throws -> CategoryListResponse {
        let userID = try request.auth.require(UserSession.self).$user.id
        let records = try await CategoryRecord.owned(by: userID, on: request.db).sort(\.$nameKey).all()
        let counts = try await expenseCounts(of: userID, on: request.db)
        return CategoryListResponse(
            categories: try records.map {
                CustomCategoryResponse(
                    category: try $0.response(), expenseCount: counts[try $0.requireID(), default: 0])
            })
    }

    private func expenseCounts(
        of userID: User.IDValue, on database: any Database
    ) async throws -> [UUID: Int] {
        let rows = try await database.sql().select()
            .column("category_id")
            .column(SQLFunction("COUNT", args: SQLLiteral.all), as: "count")
            .from(ExpenseRecord.schema)
            .where("user_id", .equal, userID)
            .where("deleted_at", .is, SQLLiteral.null)
            .groupBy("category_id")
            .all()
        return try rows.reduce(into: [:]) {
            $0[try $1.decode(column: "category_id", as: UUID.self)] =
                try $1.decode(column: "count", as: Int.self)
        }
    }

    @Sendable private func save(_ request: Request) async throws -> HTTPStatus {
        let userID = try request.auth.require(UserSession.self).$user.id
        let id = try request.parameters.require("id", as: UUID.self)
        let category = try category(id, from: request.content.decode(SaveCategoryRequest.self))

        guard !ExpenseCategory.builtIn.contains(where: { $0.nameKey == category.nameKey }) else {
            throw nameTaken
        }
        do {
            try await CategoryRecord(category, userID: userID).createOrReplace(on: request.db)
        } catch let error as any DatabaseError where error.isConstraintFailure {
            throw nameTaken
        }
        guard try await CategoryRecord.owned(by: userID, on: request.db).filter(\.$id == id).count() == 1
        else { throw Abort(.notFound) }
        return .noContent
    }

    private func category(_ id: UUID, from content: SaveCategoryRequest) throws -> ExpenseCategory {
        guard let icon = ExpenseCategory.Icon(rawValue: content.icon),
            let tint = ExpenseCategory.Tint(rawValue: content.tint),
            let category = try? ExpenseCategory(id: id, name: content.name, icon: icon, tint: tint)
        else { throw Abort(.unprocessableEntity, reason: "The name, icon or tint is not valid.") }
        return category
    }

    private var nameTaken: Abort {
        Abort(.conflict, reason: "A category with this name already exists.")
    }

    @Sendable private func delete(_ request: Request) async throws -> HTTPStatus {
        let userID = try request.auth.require(UserSession.self).$user.id
        let id = try request.parameters.require("id", as: UUID.self)
        let owned = try await CategoryRecord.owned(by: userID, on: request.db)
            .withDeleted().filter(\.$id == id).count()
        guard owned == 1 else { throw Abort(.notFound) }

        try await request.db.transaction { database in
            try await CategoryRecord.owned(by: userID, on: database).filter(\.$id == id).delete()
            try await ExpenseRecord.query(on: database)
                .withDeleted()
                .filter(\.$id.$user.$id == userID)
                .filter(\.$category.$id == id)
                .set(\.$category.$id, to: ExpenseCategory.other.id)
                .update()
        }
        return .noContent
    }
}
