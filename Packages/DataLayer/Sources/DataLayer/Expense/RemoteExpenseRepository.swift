import APIContract
import Domain
import Foundation

public struct RemoteExpenseRepository: ExpenseRepository {
    private let accounts: RemoteAccountRepository

    public init(accounts: RemoteAccountRepository) {
        self.accounts = accounts
    }

    public func list() async throws(ExpenseError) -> ExpenseList {
        let data = try await send("GET", "expenses")
        guard let response = try? JSONDecoder().decode(ExpenseListResponse.self, from: data),
            let list = ExpenseList(response)
        else { throw .unexpectedResponse }
        return list
    }

    public func save(_ expense: Expense) async throws(ExpenseError) {
        guard let body = try? JSONEncoder().encode(SaveExpenseRequest(expense)) else {
            throw .unexpectedResponse
        }
        _ = try await send("PUT", "expenses/\(expense.id)", body: body)
    }

    public func delete(_ id: Expense.ID) async throws(ExpenseError) {
        _ = try await send("DELETE", "expenses/\(id)")
    }

    private func send(
        _ method: String, _ path: String, body: Data? = nil
    ) async throws(ExpenseError) -> Data {
        do {
            return try await accounts.sendSignedIn(method, path, body: body)
        } catch .unreachable {
            throw .serverUnreachable
        } catch {
            throw .unexpectedResponse
        }
    }
}
