import APIContract
import DataLayer
import Domain
import Foundation
import Testing

struct RemoteCategoryRepositoryTests {
    private let coffee: ExpenseCategory

    init() throws {
        coffee = try ExpenseCategory(id: UUID(), name: "Coffee", icon: .cup, tint: .brown)
    }

    private func categories(_ server: StubServer) throws -> RemoteCategoryRepository {
        let session = SessionResponse(token: "secret", email: "minh@example.com")
        let url = try #require(URL(string: "http://localhost:8080"))
        return RemoteCategoryRepository(
            accounts: RemoteAccountRepository(
                server: url, transport: server, storage: MemorySessionStorage(session)))
    }

    private func listBody(icon: String = "cup") -> String {
        """
        {"categories":[{"category":{"id":"\(coffee.id)","name":"Coffee","icon":"\(icon)",
        "tint":"brown"},"expenseCount":3}]}
        """
    }

    @Test func readsTheCustomCategories() async throws {
        let server = StubServer(.status(200, body: listBody()))

        let list = try await categories(server).list()

        #expect(list == [CustomCategory(category: coffee, expenseCount: 3)])
        let request = try #require(server.requests.first)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.path() == "/categories")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer secret")
    }

    @Test func savesUnderTheIDTheAppChose() async throws {
        let server = StubServer(.status(204))

        try await categories(server).save(coffee)

        let request = try #require(server.requests.first)
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "/categories/\(coffee.id)")
        let body = try JSONDecoder().decode(SaveCategoryRequest.self, from: try #require(request.httpBody))
        #expect(body.name == "Coffee")
        #expect(body.icon == "cup")
        #expect(body.tint == "brown")
    }

    @Test func deletesByID() async throws {
        let server = StubServer(.status(204))

        try await categories(server).delete(coffee.id)

        let request = try #require(server.requests.first)
        #expect(request.httpMethod == "DELETE")
        #expect(request.url?.path() == "/categories/\(coffee.id)")
    }

    @Test(arguments: [
        (StubServer.Answer.offline, ExpenseError.serverUnreachable),
        (.status(500), .unexpectedResponse),
    ])
    func explainsWhyARequestFailed(answer: StubServer.Answer, expected: ExpenseError) async throws {
        let categories = try categories(StubServer(answer))

        await #expect(throws: expected) { try await categories.list() }
        await #expect(throws: CategoryError.server(expected)) { try await categories.save(coffee) }
        await #expect(throws: expected) { try await categories.delete(coffee.id) }
    }

    @Test func tellsWhenTheNameIsTaken() async throws {
        let categories = try categories(StubServer(.status(409)))

        await #expect(throws: CategoryError.nameTaken) { try await categories.save(coffee) }
    }

    @Test func refusesAListItCannotRead() async throws {
        let categories = try categories(StubServer(.status(200, body: listBody(icon: "rocket"))))

        await #expect(throws: ExpenseError.unexpectedResponse) { try await categories.list() }
    }
}
