import APIContract
import Domain
import Foundation
import Testing
import VaporTesting

@testable import Server

struct CategoryTests {
    private let id = UUID()

    @Test func listsTheCategoriesOfTheUserByName() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")

            #expect(try await minh.categories().isEmpty)
            let answers = [
                try await minh.saveCategory(id, .stub(name: " Pets ", icon: "paw", tint: "purple")),
                try await minh.saveCategory(UUID(), .stub(name: "books")),
                try await minh.saveCategory(UUID(), .stub(name: "Coffee")),
            ]

            #expect(answers.map(\.status) == [.noContent, .noContent, .noContent])
            let categories = try await minh.categories().map(\.category)
            #expect(categories.map(\.name) == ["books", "Coffee", "Pets"])
            #expect(categories.last?.id == id)
            #expect(categories.last?.icon == "paw")
            #expect(categories.last?.tint == "purple")
        }
    }

    @Test func countsTheExpensesInEachCategory() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let deleted = UUID()
            _ = try await minh.saveCategory(id, .stub(name: "Pets"))
            _ = try await minh.saveCategory(UUID(), .stub(name: "Travel"))
            _ = try await minh.save(UUID(), .stub(categoryID: id))
            _ = try await minh.save(UUID(), .stub(categoryID: id))
            _ = try await minh.save(deleted, .stub(categoryID: id))
            _ = try await minh.delete(deleted)

            let categories = try await minh.categories()

            #expect(categories.map { "\($0.category.name) \($0.expenseCount)" } == ["Pets 2", "Travel 0"])
        }
    }

    @Test func savingAgainChangesTheCategoryOnItsExpenses() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.saveCategory(id, .stub(name: "Pets"))
            _ = try await minh.save(UUID(), .stub(categoryID: id))

            let answer = try await minh.saveCategory(id, .stub(name: "PETS", icon: "tag"))

            #expect(answer.status == .noContent)
            #expect(try await minh.categories().map(\.category.name) == ["PETS"])
            #expect(try await minh.list().expenses.map(\.category.icon) == ["tag"])
        }
    }

    @Test func deletingMovesItsExpensesToOther() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.saveCategory(id, .stub(name: "Pets"))
            _ = try await minh.save(UUID(), .stub(title: "Vet", categoryID: id))
            _ = try await minh.save(UUID(), .stub(title: "Lunch"))

            let answers = [try await minh.deleteCategory(id), try await minh.deleteCategory(id)]

            #expect(answers.map(\.status) == [.noContent, .noContent])
            #expect(try await minh.categories().isEmpty)
            let expenses = try await minh.list().expenses
            #expect(expenses.map { "\($0.title) \($0.category.name)" } == ["Lunch Food", "Vet Other"])
        }
    }

    @Test func anExpenseThatOutlivesItsCategoryComesBackInOther() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let vet = UUID()
            _ = try await minh.saveCategory(id, .stub(name: "Pets"))
            _ = try await minh.save(vet, .stub(title: "Vet", categoryID: id))
            _ = try await minh.delete(vet)
            _ = try await minh.deleteCategory(id)

            #expect(try await minh.save(vet, .stub(title: "Vet", categoryID: id)).status == .noContent)

            #expect(try await minh.list().expenses.map(\.category.name) == ["Other"])
        }
    }

    @Test func anExpenseWrittenJustAfterItsCategoryWasDeletedGoesToOther() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.saveCategory(id, .stub(name: "Pets"))
            let pets = try #require(await CategoryRecord.find(id, on: app.db))
            let day = try #require(CalendarDay("2026-12-22"))
            let expense = try Expense(
                id: UUID(), title: "Vet", amount: Money(minorUnits: 85_000), category: ExpenseCategory(pets),
                day: day)

            _ = try await minh.deleteCategory(id)
            let userID = try #require(pets.$user.id)
            try await ExpenseRecord(expense, userID: userID).createOrReplace(on: app.db)

            #expect(try await minh.list().expenses.map(\.category.name) == ["Other"])
        }
    }

    @Test func editingADeletedCategoryDoesNotBringItBack() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.saveCategory(id, .stub(name: "Pets"))
            _ = try await minh.deleteCategory(id)

            #expect(try await minh.saveCategory(id, .stub(name: "Cats")).status == .notFound)
            #expect(try await minh.categories().isEmpty)
        }
    }

    @Test(arguments: ["Pets", "pets", "FOOD"])
    func refusesANameThatIsTaken(_ name: String) async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.saveCategory(UUID(), .stub(name: "Pets"))

            #expect(try await minh.saveCategory(id, .stub(name: name)).status == .conflict)
            #expect(try await minh.categories().count == 1)
        }
    }

    @Test func aNameIsFreeAgainAfterItsCategoryIsDeleted() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.saveCategory(id, .stub(name: "Pets"))
            _ = try await minh.deleteCategory(id)

            #expect(try await minh.saveCategory(UUID(), .stub(name: "Pets")).status == .noContent)
        }
    }

    @Test func oneOfManyRequestsForANameAtTheSameTimeWins() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")

            let statuses = try await withThrowingTaskGroup(of: HTTPStatus.self) { group in
                for _ in 0..<8 {
                    group.addTask { try await minh.saveCategory(UUID(), .stub(name: "Pets")).status }
                }
                return try await group.reduce(into: []) { $0.append($1) }
            }

            #expect(statuses.count { $0 == .noContent } == 1)
            #expect(statuses.count { $0 == .conflict } == 7)
        }
    }

    @Test(arguments: [
        SaveCategoryRequest.stub(name: " "), .stub(name: String(repeating: "a", count: 31)),
        .stub(icon: "rocket"), .stub(tint: "gold"),
    ])
    func refusesAnInvalidCategory(_ request: SaveCategoryRequest) async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")

            #expect(try await minh.saveCategory(id, request).status == .unprocessableEntity)
            #expect(try await minh.categories().isEmpty)
        }
    }

    @Test func keepsTheCategoriesOfTwoUsersApart() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let lan = try await app.signUp("lan@example.com")
            _ = try await minh.saveCategory(id, .stub(name: "Pets"))

            let answers = [
                try await lan.saveCategory(id, .stub(name: "Mine")), try await lan.deleteCategory(id),
                try await lan.save(UUID(), .stub(categoryID: id)),
            ]

            #expect(answers.map(\.status) == [.notFound, .notFound, .unprocessableEntity])
            #expect(try await lan.categories().isEmpty)
            #expect(try await lan.saveCategory(UUID(), .stub(name: "Pets")).status == .noContent)
            #expect(try await minh.categories().map(\.category.name) == ["Pets"])
        }
    }

    @Test func builtInCategoriesCannotBeChanged() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.save(UUID(), .stub())

            let answers = [
                try await minh.saveCategory(ExpenseCategory.food.id, .stub(name: "Meals")),
                try await minh.deleteCategory(ExpenseCategory.food.id),
            ]

            #expect(answers.map(\.status) == [.notFound, .notFound])
            #expect(try await minh.list().expenses.map(\.category.name) == ["Food"])
        }
    }

    @Test func needsASession() async throws {
        try await withServer { app in
            let stranger = Client(app: app, token: "guess")

            let answers = [
                try await stranger.send(.GET, "categories"),
                try await stranger.saveCategory(id, .stub(name: "Pets")),
                try await stranger.deleteCategory(id),
            ]

            #expect(answers.map(\.status) == [.unauthorized, .unauthorized, .unauthorized])
        }
    }
}
