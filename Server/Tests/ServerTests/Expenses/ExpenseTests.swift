import APIContract
import Domain
import Foundation
import Testing
import VaporTesting

@testable import Server

struct ExpenseTests {
    private let id = UUID()

    @Test func listsASavedExpense() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")

            let saved = try await minh.save(
                id, .stub(title: " Lunch ", amount: 85_000, location: "Ben Thanh", notes: "With Lan"))
            #expect(saved.status == .noContent)

            let list = try await minh.list()
            let expense = try #require(list.expenses.first)
            #expect(list.expenses.count == 1)
            #expect(expense.id == id)
            #expect(expense.title == "Lunch")
            #expect(expense.amount == 85_000)
            #expect(expense.category.name == "Food")
            #expect(expense.day == "2026-12-22")
            #expect(expense.location == "Ben Thanh")
            #expect(expense.notes == "With Lan")
        }
    }

    @Test func listsTheLatestDayFirstAndTheLatestEntryFirstWithinIt() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let entries = [
                ("Taxi", "2026-12-21"), ("Coffee", "2026-12-22"), ("Rent", "2026-12-01"),
                ("Lunch", "2026-12-22"),
            ]
            for (title, day) in entries {
                _ = try await minh.save(UUID(), .stub(title: title, day: day))
            }

            #expect(try await minh.list().expenses.map(\.title) == ["Lunch", "Coffee", "Taxi", "Rent"])
        }
    }

    @Test func addsUpTheList() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let empty = try await minh.list()
            #expect(empty.total == 0)
            #expect(empty.count == 0)

            _ = try await minh.save(UUID(), .stub(amount: 85_000))
            _ = try await minh.save(UUID(), .stub(amount: 999_999_999_999))

            let list = try await minh.list()
            #expect(list.total == 1_000_000_084_999)
            #expect(list.count == 2)
        }
    }

    @Test func savingAgainReplacesTheExpenseAndKeepsItsPlace() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.save(id, .stub(title: "Lunch"))
            _ = try await minh.save(UUID(), .stub(title: "Coffee"))

            _ = try await minh.save(id, .stub(title: "Late lunch", amount: 90_000))

            let list = try await minh.list()
            #expect(list.expenses.map(\.title) == ["Coffee", "Late lunch"])
            #expect(list.expenses.last?.amount == 90_000)
        }
    }

    @Test func identicalRequestsAtTheSameTimeLeaveOneExpense() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")

            let statuses = try await withThrowingTaskGroup(of: HTTPStatus.self) { group in
                for _ in 0..<8 {
                    group.addTask { [id] in try await minh.save(id, .stub()).status }
                }
                return try await group.reduce(into: []) { $0.append($1) }
            }

            #expect(statuses == Array(repeating: .noContent, count: 8))
            #expect(try await minh.list().count == 1)
        }
    }

    @Test func keepsTheExpensesOfTwoUsersApartEvenWithTheSameID() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let lan = try await app.signUp("lan@example.com")
            let first = try await minh.save(id, .stub(title: "Lunch"))

            let second = try await lan.save(id, .stub(title: "Taxi"))

            #expect(second.status == first.status)
            #expect(try await minh.list().expenses.map(\.title) == ["Lunch"])
            #expect(try await lan.list().expenses.map(\.title) == ["Taxi"])
        }
    }

    @Test func aDeletedExpenseComesBackInItsPlaceWhenItIsSavedAgain() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.save(id, .stub(title: "Lunch", amount: 85_000))
            _ = try await minh.save(UUID(), .stub(title: "Coffee", amount: 45_000))

            #expect(try await minh.delete(id).status == .noContent)
            let shorter = try await minh.list()
            #expect(shorter.expenses.map(\.title) == ["Coffee"])
            #expect(shorter.total == 45_000)
            #expect(shorter.count == 1)

            _ = try await minh.save(id, .stub(title: "Lunch", amount: 85_000))
            let restored = try await minh.list()
            #expect(restored.expenses.map(\.title) == ["Coffee", "Lunch"])
            #expect(restored.total == 130_000)
        }
    }

    @Test func deletingAgainIsNotAnError() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            _ = try await minh.save(id, .stub())

            let statuses = [
                try await minh.delete(id).status, try await minh.delete(id).status,
                try await minh.delete(UUID()).status,
            ]

            #expect(statuses == [.noContent, .noContent, .noContent])
        }
    }

    @Test func deletesOnlyTheExpenseOfTheUser() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let lan = try await app.signUp("lan@example.com")
            _ = try await minh.save(id, .stub(title: "Lunch"))
            _ = try await lan.save(id, .stub(title: "Taxi"))

            _ = try await lan.delete(id)

            #expect(try await minh.list().expenses.map(\.title) == ["Lunch"])
            #expect(try await lan.list().count == 0)
        }
    }

    @Test func savesTheLongestNotesInAnyScript() async throws {
        let notes = String(repeating: "👨‍👩‍👧‍👦", count: Expense.maximumNotesLength)
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")

            // Only a running server applies the limit on the size of a request.
            let answer = try await app.testing(method: .running(port: 0))
                .sendRequest(.PUT, "expenses/\(id)") { request in
                    request.headers.bearerAuthorization = BearerAuthorization(token: minh.token)
                    try request.content.encode(SaveExpenseRequest.stub(notes: notes))
                }

            #expect(answer.status == .noContent)
            #expect(try await minh.list().expenses.map(\.notes) == [notes])
        }
    }

    @Test(arguments: [
        SaveExpenseRequest.stub(title: " "), .stub(amount: 0), .stub(day: "2026-02-30"),
        .stub(categoryID: UUID()),
    ])
    func refusesAnInvalidExpense(_ request: SaveExpenseRequest) async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")

            #expect(try await minh.save(id, request).status == .unprocessableEntity)
            #expect(try await minh.list().count == 0)
        }
    }

    @Test func needsASession() async throws {
        try await withServer { app in
            let stranger = Client(app: app, token: "guess")

            let answers = [
                try await stranger.save(id, .stub()), try await stranger.send(.GET, "expenses"),
                try await stranger.delete(id),
            ]

            #expect(answers.map(\.status) == [.unauthorized, .unauthorized, .unauthorized])
        }
    }
}
