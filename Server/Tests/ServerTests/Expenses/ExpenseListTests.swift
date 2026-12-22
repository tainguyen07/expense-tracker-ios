import APIContract
import Domain
import Foundation
import Testing
import VaporTesting

@testable import Server

struct ExpenseListTests {
    private func withExpenses(_ test: (Client) async throws -> Void) async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let entries: [(String, Int, ExpenseCategory, String)] = [
                ("Taxi", 185_000, .transportation, "2026-12-12"), ("Lunch", 85_000, .food, "2026-12-22"),
                ("Dinner", 420_000, .food, "2026-12-20"), ("Bus", 14_000, .transportation, "2026-12-15"),
                ("Bill", 740_000, .utilities, "2026-12-20"), ("Rent", 420_000, .utilities, "2026-11-30"),
            ]
            for (title, amount, category, day) in entries {
                let request = SaveExpenseRequest.stub(
                    title: title, amount: amount, categoryID: category.id, day: day)
                _ = try await minh.save(UUID(), request)
            }
            try await test(minh)
        }
    }

    @Test(arguments: [
        (ExpenseOrder.newestFirst, ["Lunch", "Bill", "Dinner", "Bus", "Taxi", "Rent"]),
        (.oldestFirst, ["Rent", "Taxi", "Bus", "Dinner", "Bill", "Lunch"]),
        (.highestAmount, ["Bill", "Dinner", "Rent", "Taxi", "Lunch", "Bus"]),
        (.lowestAmount, ["Bus", "Lunch", "Taxi", "Rent", "Dinner", "Bill"]),
        (.category, ["Lunch", "Dinner", "Bus", "Taxi", "Bill", "Rent"]),
    ])
    func sortsAndPagesInTheSameOrder(_ order: ExpenseOrder, _ titles: [String]) async throws {
        try await withExpenses { minh in
            let whole = try await minh.list(ExpenseListRequest(order: order.rawValue))
            #expect(whole.expenses.map(\.title) == titles)
            #expect(whole.next == nil)

            var paged: [String] = []
            var page = try await minh.list(ExpenseListRequest(order: order.rawValue, limit: 1))
            paged += page.expenses.map(\.title)
            while let next = page.next, paged.count < 10 {
                page = try await minh.list(
                    ExpenseListRequest(order: order.rawValue, after: next, limit: 1))
                paged += page.expenses.map(\.title)
            }
            #expect(paged == titles)
        }
    }

    @Test func placesACustomCategoryAmongTheBuiltInOnesByName() async throws {
        try await withExpenses { minh in
            let gifts = UUID()
            _ = try await minh.saveCategory(gifts, .stub(name: "gifts"))
            _ = try await minh.save(UUID(), .stub(title: "Card", categoryID: gifts, day: "2026-12-01"))

            let list = try await minh.list(ExpenseListRequest(order: ExpenseOrder.category.rawValue))

            #expect(list.expenses.map(\.title) == ["Lunch", "Dinner", "Card", "Bus", "Taxi", "Bill", "Rent"])
        }
    }

    @Test func keepsTheFirstAndLastDayOfARange() async throws {
        try await withExpenses { minh in
            let list = try await minh.list(ExpenseListRequest(from: "2026-12-12", to: "2026-12-20"))

            #expect(list.expenses.map(\.title) == ["Bill", "Dinner", "Bus", "Taxi"])
            #expect(list.total == 1_359_000)
            #expect(list.count == 4)
        }
    }

    @Test func acceptsARangeOpenAtOneEnd() async throws {
        try await withExpenses { minh in
            let since = try await minh.list(ExpenseListRequest(from: "2026-12-20"))
            #expect(since.expenses.map(\.title) == ["Lunch", "Bill", "Dinner"])

            let until = try await minh.list(ExpenseListRequest(to: "2026-12-12"))
            #expect(until.expenses.map(\.title) == ["Taxi", "Rent"])
        }
    }

    @Test func keepsAnyOfTheChosenCategories() async throws {
        try await withExpenses { minh in
            let food = try await minh.list(ExpenseListRequest(category: [ExpenseCategory.food.id]))
            #expect(food.expenses.map(\.title) == ["Lunch", "Dinner"])

            let both = try await minh.list(
                ExpenseListRequest(
                    from: "2026-12-01", category: [ExpenseCategory.food.id, ExpenseCategory.utilities.id]))
            #expect(both.expenses.map(\.title) == ["Lunch", "Bill", "Dinner"])
            #expect(both.total == 1_245_000)
        }
    }

    @Test func addsUpEverythingThatMatchesOnEveryPage() async throws {
        try await withExpenses { minh in
            let first = try await minh.list(ExpenseListRequest(from: "2026-12-01", limit: 2))
            #expect(first.expenses.count == 2)
            #expect(first.total == 1_444_000)
            #expect(first.count == 5)

            let last = try await minh.list(
                ExpenseListRequest(from: "2026-12-01", after: try #require(first.next), limit: 3))
            #expect(last.expenses.map(\.title) == ["Dinner", "Bus", "Taxi"])
            #expect(last.total == 1_444_000)
            #expect(last.count == 5)
            #expect(last.next == nil)
        }
    }

    @Test func neverRepeatsAnExpenseSavedByAClockFinerThanTheDatabase() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let userID = try #require(try await User.query(on: app.db).first()).requireID()
            let day = try #require(CalendarDay("2026-12-22"))
            for step in 0..<8 {
                let expense = try Expense(
                    id: UUID(), title: "\(step)", amount: Money(minorUnits: 1), category: .food, day: day)
                let createdAt = Date(timeIntervalSinceReferenceDate: 800_000_000 + Double(step) * 1.000_000_3)
                try await ExpenseRecord(expense, userID: userID, createdAt: createdAt)
                    .createOrReplace(on: app.db)
            }

            var titles: [String] = []
            var next: String?
            repeat {
                let page = try await minh.list(ExpenseListRequest(after: next, limit: 1))
                titles += page.expenses.map(\.title)
                next = page.next
            } while next != nil && titles.count < 20

            #expect(titles == ["7", "6", "5", "4", "3", "2", "1", "0"])
        }
    }

    @Test func continuesAfterAnExpenseThatWasDeletedMeanwhile() async throws {
        try await withExpenses { minh in
            let first = try await minh.list(ExpenseListRequest(limit: 2))
            let last = try #require(first.expenses.last)
            _ = try await minh.delete(last.id)

            let next = try await minh.list(ExpenseListRequest(after: first.next, limit: 1))

            #expect(next.expenses.map(\.title) == ["Dinner"])
        }
    }

    @Test func continuesFromTheOldPlaceOfAnExpenseThatWasMovedMeanwhile() async throws {
        try await withExpenses { minh in
            let first = try await minh.list(ExpenseListRequest(limit: 2))
            let last = try #require(first.expenses.last)
            _ = try await minh.save(last.id, .stub(title: "Moved", day: "2026-12-01"))

            let next = try await minh.list(ExpenseListRequest(after: first.next, limit: 3))

            #expect(next.expenses.map(\.title) == ["Dinner", "Bus", "Taxi"])
        }
    }

    @Test func sendsFiftyExpensesUnlessAskedOtherwise() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            for _ in 0..<51 { _ = try await minh.save(UUID(), .stub()) }

            let list = try await minh.list()

            #expect(list.expenses.count == 50)
            #expect(list.count == 51)
            #expect(list.next != nil)
        }
    }

    @Test(arguments: [
        ExpenseListRequest(from: "yesterday"), ExpenseListRequest(to: "2026-02-30"),
        ExpenseListRequest(from: "2026-12-22", to: "2026-12-21"), ExpenseListRequest(order: "random"),
        ExpenseListRequest(after: "tomorrow"), ExpenseListRequest(limit: 0), ExpenseListRequest(limit: 1_001),
    ])
    func refusesAQuestionItCannotAnswer(_ query: ExpenseListRequest) async throws {
        try await withExpenses { minh in
            let answer = try await minh.answer(to: query)
            #expect(answer.status == .unprocessableEntity)
        }
    }

    @Test func neverContinuesWithTheExpensesOfSomeoneElse() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let lan = try await app.signUp("lan@example.com")
            for title in ["Tea", "Cake"] { _ = try await lan.save(UUID(), .stub(title: title)) }
            _ = try await minh.save(UUID(), .stub(title: "Taxi", day: "2026-12-01"))
            let next = try #require(try await lan.list(ExpenseListRequest(limit: 1)).next)

            let list = try await minh.list(ExpenseListRequest(after: next))

            #expect(list.expenses.map(\.title) == ["Taxi"])
        }
    }

    @Test func neverComparesWithTheCategoryOfSomeoneElse() async throws {
        try await withServer { app in
            let minh = try await app.signUp("minh@example.com")
            let lan = try await app.signUp("lan@example.com")
            let books = UUID()
            _ = try await lan.saveCategory(books, .stub(name: "Books"))
            for title in ["Novel", "Atlas"] {
                _ = try await lan.save(UUID(), .stub(title: title, categoryID: books))
            }
            _ = try await minh.save(UUID(), .stub(title: "Lunch"))
            let byCategory = ExpenseOrder.category.rawValue
            let next = try #require(
                try await lan.list(ExpenseListRequest(order: byCategory, limit: 1)).next)

            let list = try await minh.list(ExpenseListRequest(order: byCategory, after: next))

            #expect(list.expenses.isEmpty)
        }
    }
}
