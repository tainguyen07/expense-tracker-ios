import APIContract
import DataLayer
import Domain
import Foundation
import Testing

struct RemoteExpenseRepositoryTests {
    private let session = SessionResponse(token: "secret", email: "minh@example.com")
    private let lunch: Expense

    init() throws {
        lunch = try Expense(
            id: UUID(),
            title: "Lunch",
            amount: Money(minorUnits: 85_000),
            category: .food,
            day: try #require(CalendarDay("2026-12-22")),
            location: "Bến Thành",
            notes: "With Linh"
        )
    }

    private func accounts(_ server: StubServer) throws -> RemoteAccountRepository {
        let url = try #require(URL(string: "http://localhost:8080"))
        return RemoteAccountRepository(
            server: url, transport: server, storage: MemorySessionStorage(session))
    }

    private func listBody(day: String = "2026-12-22", icon: String = "forkAndKnife") -> String {
        """
        {"expenses":[{"id":"\(lunch.id)","title":"Lunch","amount":85000,"day":"\(day)",
        "location":"Bến Thành","notes":"With Linh","category":{"id":"\(ExpenseCategory.food.id)",
        "name":"Food","icon":"\(icon)","tint":"orange"}}],"total":2450000,"count":18,"next":"page 2"}
        """
    }

    @Test func readsTheListWithItsTotal() async throws {
        let server = StubServer(.status(200, body: listBody()))

        let list = try await RemoteExpenseRepository(accounts: accounts(server))
            .list(ExpenseQuery(), after: nil, limit: 50)

        #expect(
            list
                == ExpenseList(
                    expenses: [lunch], total: Money(minorUnits: 2_450_000), count: 18, next: "page 2"))
        let request = try #require(server.requests.first)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.path() == "/expenses")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer secret")
    }

    @Test func asksOnlyForWhatMatches() async throws {
        let server = StubServer(.status(200, body: listBody()))
        let days = try #require(CalendarDay("2026-12-01"))...lunch.day

        _ = try await RemoteExpenseRepository(accounts: accounts(server)).list(
            ExpenseQuery(days: days, categories: [ExpenseCategory.food.id], order: .highestAmount),
            after: "page 2", limit: 20)

        let url = try #require(server.requests.first?.url)
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        #expect(url.path() == "/expenses")
        #expect(
            Set(items) == [
                URLQueryItem(name: "from", value: "2026-12-01"),
                URLQueryItem(name: "to", value: "2026-12-22"),
                URLQueryItem(name: "category", value: ExpenseCategory.food.id.uuidString),
                URLQueryItem(name: "order", value: "highestAmount"),
                URLQueryItem(name: "after", value: "page 2"),
                URLQueryItem(name: "limit", value: "20"),
            ])
    }

    @Test func savesUnderTheIDTheAppChose() async throws {
        let server = StubServer(.status(204))

        try await RemoteExpenseRepository(accounts: accounts(server)).save(lunch)

        let request = try #require(server.requests.first)
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/expenses/\(lunch.id)")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer secret")
        let body = try JSONDecoder().decode(SaveExpenseRequest.self, from: try #require(request.httpBody))
        #expect(body.title == "Lunch")
        #expect(body.amount == 85_000)
        #expect(body.categoryID == ExpenseCategory.food.id)
        #expect(body.day == "2026-12-22")
        #expect(body.location == "Bến Thành")
        #expect(body.notes == "With Linh")
    }

    @Test func deletesByID() async throws {
        let server = StubServer(.status(204))

        try await RemoteExpenseRepository(accounts: accounts(server)).delete(lunch.id)

        let request = try #require(server.requests.first)
        #expect(request.httpMethod == "DELETE")
        #expect(request.url?.path() == "/expenses/\(lunch.id)")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer secret")
    }

    @Test(arguments: [
        (StubServer.Answer.offline, ExpenseError.serverUnreachable),
        (.status(500), .unexpectedResponse),
    ])
    func explainsWhyARequestFailed(answer: StubServer.Answer, expected: ExpenseError) async throws {
        let expenses = RemoteExpenseRepository(accounts: try accounts(StubServer(answer)))

        await #expect(throws: expected) { try await expenses.list(ExpenseQuery(), after: nil, limit: 50) }
        await #expect(throws: expected) { try await expenses.save(lunch) }
        await #expect(throws: expected) { try await expenses.delete(lunch.id) }
    }

    @Test func refusesAListItCannotRead() async throws {
        for body in ["not json", listBody(day: "2026-02-30"), listBody(icon: "rocket")] {
            let server = StubServer(.status(200, body: body))
            let expenses = RemoteExpenseRepository(accounts: try accounts(server))

            await #expect(throws: ExpenseError.unexpectedResponse) {
                try await expenses.list(ExpenseQuery(), after: nil, limit: 50)
            }
        }
    }

    @Test func endsTheSessionTheServerNoLongerAccepts() async throws {
        let accounts = try accounts(StubServer(.status(401)))

        await #expect(throws: ExpenseError.self) {
            try await RemoteExpenseRepository(accounts: accounts)
                .list(ExpenseQuery(), after: nil, limit: 50)
        }

        let account = await accounts.accounts().first { _ in true }
        #expect(account == .some(nil))
    }

    @Test func sendsNothingWhenNobodyIsSignedIn() async throws {
        let server = StubServer(.status(200, body: listBody()))
        let accounts = try accounts(server)
        await accounts.signOut()
        let sent = server.requests.count

        await #expect(throws: ExpenseError.self) {
            try await RemoteExpenseRepository(accounts: accounts)
                .list(ExpenseQuery(), after: nil, limit: 50)
        }

        #expect(server.requests.count == sent)
    }
}
