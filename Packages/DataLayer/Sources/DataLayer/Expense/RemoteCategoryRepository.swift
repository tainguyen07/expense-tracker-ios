import APIContract
import Domain
import Foundation

public struct RemoteCategoryRepository: CategoryRepository {
    private let accounts: RemoteAccountRepository

    public init(accounts: RemoteAccountRepository) {
        self.accounts = accounts
    }

    public func list() async throws(ExpenseError) -> [CustomCategory] {
        let data: Data
        do {
            data = try await accounts.sendSignedIn("GET", "categories")
        } catch {
            throw ExpenseError(error)
        }
        guard let response = try? JSONDecoder().decode(CategoryListResponse.self, from: data) else {
            throw .unexpectedResponse
        }
        let categories = response.categories.compactMap(CustomCategory.init)
        guard categories.count == response.categories.count else { throw .unexpectedResponse }
        return categories
    }

    public func save(_ category: ExpenseCategory) async throws(CategoryError) {
        guard let body = try? JSONEncoder().encode(SaveCategoryRequest(category)) else {
            throw .server(.unexpectedResponse)
        }
        do {
            _ = try await accounts.sendSignedIn("PUT", "categories/\(category.id)", body: body)
        } catch .refused(status: 409) {
            throw .nameTaken
        } catch {
            throw .server(ExpenseError(error))
        }
    }

    public func delete(_ id: ExpenseCategory.ID) async throws(ExpenseError) {
        do {
            _ = try await accounts.sendSignedIn("DELETE", "categories/\(id)")
        } catch {
            throw ExpenseError(error)
        }
    }
}
