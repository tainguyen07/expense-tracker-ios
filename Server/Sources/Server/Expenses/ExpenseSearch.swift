import APIContract
import Domain
import Fluent
import FluentSQLiteDriver
import Vapor

/// The expenses of one person that match a request, one page at a time.
struct ExpenseSearch {
    private let userID: User.IDValue
    private let from: CalendarDay?
    private let to: CalendarDay?
    private let categories: [UUID]
    private let order: ExpenseOrder
    private let after: Place?
    private let limit: Int

    init(_ request: ExpenseListRequest, userID: User.IDValue) throws {
        self.userID = userID
        from = try request.from.map(Self.day)
        to = try request.to.map(Self.day)
        if let from, let to, from > to {
            throw Abort(.unprocessableEntity, reason: "The first day must not be after the last day.")
        }
        categories = request.category ?? []
        guard let order = ExpenseOrder(rawValue: request.order ?? ExpenseOrder.newestFirst.rawValue) else {
            throw Abort(.unprocessableEntity, reason: "The order is not known.")
        }
        self.order = order
        after = try request.after.map(Self.place)
        limit = request.limit ?? 50
        guard (1...1_000).contains(limit) else {
            throw Abort(.unprocessableEntity, reason: "The limit must be from 1 to 1,000.")
        }
    }

    private static func day(_ text: String) throws -> CalendarDay {
        guard let day = CalendarDay(text) else {
            throw Abort(.unprocessableEntity, reason: "A day must look like 2026-12-22.")
        }
        return day
    }

    private static func place(_ text: String) throws -> Place {
        guard let place = Place(text) else {
            throw Abort(.unprocessableEntity, reason: "The page to continue with is not known.")
        }
        return place
    }

    func run(on database: any Database) async throws -> ExpenseListResponse {
        let found = try await firstMatches(on: database)
        let page = found.prefix(limit)
        return ExpenseListResponse(
            expenses: try page.map { try $0.response() },
            total: try await matching(on: database).sum(\.$amount) ?? 0,
            count: try await matching(on: database).count(\.$day),
            next: found.count > limit ? try page.last.map(Place.init)?.description : nil
        )
    }

    private func matching(on database: any Database) -> QueryBuilder<ExpenseRecord> {
        let query = ExpenseRecord.query(on: database).filter(\.$id.$user.$id == userID)
        if let from { query.filter(\.$day >= from.description) }
        if let to { query.filter(\.$day <= to.description) }
        if !categories.isEmpty { query.filter(\.$category.$id ~~ categories) }
        return query
    }

    /// Reads one expense more than the limit, which tells whether another page follows.
    private func firstMatches(on database: any Database) async throws -> [ExpenseRecord] {
        let query = matching(on: database).with(\.$category, withDeleted: true).limit(limit + 1)
        for column in order.columns {
            query.sort(.sql(embed: "\(ident: column) \(unsafeRaw: order.isDescending ? "DESC" : "ASC")"))
        }
        if let after {
            let columns = SQLList(order.columns.map { SQLIdentifier($0) })
            let values = SQLList(order.columns.map(after.value))
            query.filter(
                .sql(embed: "(\(columns)) \(unsafeRaw: order.isDescending ? "<" : ">") (\(values))")
            )
        }
        return try await query.all()
    }
}

/// Where an expense stood when it was read. It may be edited or deleted before the next page is asked for.
private struct Place: CustomStringConvertible {
    private let day: String
    private let amount: Int
    private let createdAt: Date
    private let id: UUID

    init(_ expense: ExpenseRecord) throws {
        day = expense.day
        amount = expense.amount
        createdAt = expense.createdAt
        id = try expense.requireID().expenseID
    }

    init?(_ text: String) {
        let parts = text.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 4, CalendarDay(parts[0]) != nil, let amount = Int(parts[1]),
            let createdAt = Double(parts[2]), createdAt.isFinite, let id = UUID(uuidString: parts[3])
        else { return nil }
        day = parts[0]
        self.amount = amount
        self.createdAt = Date(timeIntervalSince1970: createdAt)
        self.id = id
    }

    var description: String {
        "\(day),\(amount),\(createdAt.timeIntervalSince1970),\(id)"
    }

    func value(of column: String) -> any SQLExpression {
        switch column {
        case "day": SQLBind(day)
        case "amount": SQLBind(amount)
        case "created_at": SQLBind(createdAt)
        default: SQLBind(id)
        }
    }
}

extension ExpenseOrder {
    fileprivate var isDescending: Bool { self == .newestFirst || self == .highestAmount }

    /// Ends with the ID, so two expenses never share a place. `AddExpenseIndexes` has the same columns.
    fileprivate var columns: [String] {
        switch self {
        case .newestFirst, .oldestFirst: ["day", "created_at", "id"]
        case .highestAmount, .lowestAmount: ["amount", "day", "created_at", "id"]
        }
    }
}

struct AddExpenseIndexes: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.transaction { database in
            let sql = try database.sql()
            try await sql.raw("CREATE INDEX expenses_by_day ON expenses (user_id, day, created_at, id)").run()
            try await sql.raw(
                "CREATE INDEX expenses_by_amount ON expenses (user_id, amount, day, created_at, id)"
            ).run()
        }
    }

    func revert(on database: any Database) async throws {
        try await database.sql().drop(index: "expenses_by_amount").run()
        try await database.sql().drop(index: "expenses_by_day").run()
    }
}
