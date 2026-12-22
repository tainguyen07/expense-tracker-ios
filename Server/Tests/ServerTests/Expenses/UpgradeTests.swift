import Domain
import Fluent
import Foundation
import Testing
import Vapor

@testable import Server

struct UpgradeTests {
    @Test func customCategoriesKeepTheExpensesThatWereThere() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.save(UUID(), .stub(title: "Lunch"))
            let database = try oneConnection(of: app)
            try await AddCustomCategories().revert(on: database)
            await #expect(throws: (any Error).self) { try await minh.categories() }

            try await AddCustomCategories().prepare(on: database)

            #expect(try await minh.list().expenses.map(\.title) == ["Lunch"])
            #expect(try await minh.categories().isEmpty)
            #expect(try await CategoryRecord.query(on: app.db).count() == ExpenseCategory.builtIn.count)
            #expect(try await minh.saveCategory(UUID(), .stub(name: "Pets")).status == .noContent)
        }
    }

    @Test func anUpgradeThatWasInterruptedCanRunAgain() async throws {
        try await withServer { app in
            let database = try oneConnection(of: app)
            try await AddCustomCategories().revert(on: database)
            try await database.sql().raw("CREATE INDEX category_names ON categories (name)").run()
            await #expect(throws: (any Error).self) { try await AddCustomCategories().prepare(on: database) }

            try await database.sql().raw("DROP INDEX category_names").run()
            try await AddCustomCategories().prepare(on: database)

            #expect(try await CategoryRecord.query(on: database).count() == ExpenseCategory.builtIn.count)
        }
    }

    // A connection does not notice that another one removed a column until it reads the table again.
    private func oneConnection(of app: Application) throws -> any Database {
        try #require(app.databases.database(logger: app.logger, on: app.eventLoopGroup.any()))
    }
}
