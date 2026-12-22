import APIContract
import Domain
import Fluent
import FluentSQLiteDriver
import Vapor

final class ExpenseRecord: Model, @unchecked Sendable {
    static let schema = "expenses"

    // The app creates the ID, so only the pair with the user is unique.
    final class Key: Fields, Hashable, @unchecked Sendable {
        @Parent(key: "user_id") var user: User
        @Field(key: "id") var expenseID: UUID

        init() {}

        init(userID: User.IDValue, expenseID: UUID) {
            $user.id = userID
            self.expenseID = expenseID
        }

        static func == (lhs: Key, rhs: Key) -> Bool {
            lhs.$user.id == rhs.$user.id && lhs.expenseID == rhs.expenseID
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine($user.id)
            hasher.combine(expenseID)
        }
    }

    @CompositeID var id: Key?
    @Field(key: "title") var title: String
    @Field(key: "amount") var amount: Int
    @Parent(key: "category_id") var category: CategoryRecord
    @Field(key: "day") var day: String
    @Field(key: "location") var location: String
    @Field(key: "notes") var notes: String
    @Field(key: "created_at") var createdAt: Date
    // A deleted expense keeps its row, so saving it again puts it back in its old place.
    @Timestamp(key: "deleted_at", on: .delete) var deletedAt: Date?

    init() {}

    init(_ expense: Expense, userID: User.IDValue, createdAt: Date = Date()) {
        id = Key(userID: userID, expenseID: expense.id)
        title = expense.title
        amount = expense.amount.minorUnits
        $category.id = expense.category.id
        day = expense.day.description
        location = expense.location
        notes = expense.notes
        // SQLite dates are read back in whole microseconds, and the next page starts from what was read.
        self.createdAt = Date(
            timeIntervalSinceReferenceDate: (createdAt.timeIntervalSinceReferenceDate * 1e6).rounded() / 1e6)
    }

    /// Puts the expense in Other when its category has just been deleted.
    func createOrReplace(on database: any Database) async throws {
        try await database.sql().insert(into: Self.schema)
            .fluentModel(self)
            .onConflict(with: ["user_id", "id"]) { update in
                ["title", "amount", "category_id", "day", "location", "notes"]
                    .reduce(update) { $0.set(excludedValueOf: $1) }
                    .set("deleted_at", to: SQLLiteral.null)
            }
            .run()
        let key = try requireID()
        try await database.sql().update(Self.schema)
            .set("category_id", to: ExpenseCategory.other.id)
            .where("user_id", .equal, key.$user.id)
            .where("id", .equal, key.expenseID)
            .where(
                "category_id", .in,
                SQLSubquery.select {
                    $0.column("id").from(CategoryRecord.schema).where("deleted_at", .isNot, SQLLiteral.null)
                }
            )
            .run()
    }

    func response() throws -> ExpenseResponse {
        ExpenseResponse(
            id: try requireID().expenseID,
            title: title,
            amount: amount,
            category: try category.response(),
            day: day,
            location: location,
            notes: notes
        )
    }
}

struct CreateExpenses: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(ExpenseRecord.schema)
            .field("user_id", .uuid, .required, .references(User.schema, .id, onDelete: .cascade))
            .field("id", .uuid, .required)
            .field("title", .string, .required)
            .field("amount", .int64, .required)
            .field("category_id", .uuid, .required, .references(CategoryRecord.schema, .id))
            .field("day", .string, .required)
            .field("location", .string, .required)
            .field("notes", .string, .required)
            .field("created_at", .datetime, .required)
            .compositeIdentifier(over: "user_id", "id")
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema(ExpenseRecord.schema).delete()
    }
}

struct AddDeletionToExpenses: AsyncMigration {
    func prepare(on database: any Database) async throws {
        try await database.schema(ExpenseRecord.schema).field("deleted_at", .datetime).update()
    }

    func revert(on database: any Database) async throws {
        try await database.schema(ExpenseRecord.schema).deleteField("deleted_at").update()
    }
}
