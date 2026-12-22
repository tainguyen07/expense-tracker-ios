import APIContract
import Domain
import Fluent
import Vapor

struct ExpenseController: RouteCollection {
    func boot(routes: any RoutesBuilder) {
        let expenses = routes.grouped(SessionAuthenticator(), UserSession.guardMiddleware())
            .grouped("expenses")
        expenses.get(use: list)
        // 1,000 characters of notes can be 25 KB of emoji, more than the default limit of 16 KB.
        expenses.on(.PUT, ":id", body: .collect(maxSize: "64kb"), use: save)
        expenses.delete(":id", use: delete)
    }

    @Sendable private func list(_ request: Request) async throws -> ExpenseListResponse {
        let userID = try request.auth.require(UserSession.self).$user.id
        let records = try await ExpenseRecord.query(on: request.db)
            .filter(\.$id.$user.$id == userID)
            .with(\.$category, withDeleted: true)
            .sort(\.$day, .descending)
            .sort(\.$createdAt, .descending)
            .all()
        return ExpenseListResponse(
            expenses: try records.map { try $0.response() },
            total: records.reduce(0) { $0 + $1.amount },
            count: records.count
        )
    }

    @Sendable private func save(_ request: Request) async throws -> HTTPStatus {
        let userID = try request.auth.require(UserSession.self).$user.id
        let id = try request.parameters.require("id", as: UUID.self)
        let content = try request.content.decode(SaveExpenseRequest.self)

        let category = try await category(content.categoryID, for: userID, on: request.db)
        guard let day = CalendarDay(content.day) else {
            throw Abort(.unprocessableEntity, reason: "The day must look like 2026-12-22.")
        }
        do {
            let expense = try Expense(
                id: id,
                title: content.title,
                amount: Money(minorUnits: content.amount),
                category: category,
                day: day,
                location: content.location,
                notes: content.notes
            )
            try await ExpenseRecord(expense, userID: userID).createOrReplace(on: request.db)
        } catch is ExpenseProblems {
            throw Abort(.unprocessableEntity, reason: "The title, amount, location or notes are not valid.")
        }
        return .noContent
    }

    private func category(
        _ id: UUID, for userID: User.IDValue, on database: any Database
    ) async throws -> ExpenseCategory {
        let record = try await CategoryRecord.usable(by: userID, on: database)
            .withDeleted().filter(\.$id == id).first()
        guard let record else {
            throw Abort(.unprocessableEntity, reason: "The category does not exist.")
        }
        return record.deletedAt == nil ? try ExpenseCategory(record) : .other
    }

    @Sendable private func delete(_ request: Request) async throws -> HTTPStatus {
        let userID = try request.auth.require(UserSession.self).$user.id
        let id = try request.parameters.require("id", as: UUID.self)
        try await ExpenseRecord.query(on: request.db)
            .filter(\.$id.$user.$id == userID)
            .filter(\.$id.$expenseID == id)
            .delete()
        return .noContent
    }
}
