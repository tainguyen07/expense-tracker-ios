import APIContract
import Domain
import Foundation
import VaporTesting

struct Client {
    let app: Application
    let token: String

    func send(
        _ method: HTTPMethod, _ path: String, _ prepare: (inout TestingHTTPRequest) throws -> Void = { _ in }
    ) async throws -> TestingHTTPResponse {
        try await app.testing().sendRequest(method, path) { request in
            request.headers.bearerAuthorization = BearerAuthorization(token: token)
            try prepare(&request)
        }
    }

    func save(_ id: UUID, _ expense: SaveExpenseRequest) async throws -> TestingHTTPResponse {
        try await send(.PUT, "expenses/\(id)") { try $0.content.encode(expense) }
    }

    func delete(_ id: UUID) async throws -> TestingHTTPResponse {
        try await send(.DELETE, "expenses/\(id)")
    }

    func saveCategory(_ id: UUID, _ category: SaveCategoryRequest) async throws -> TestingHTTPResponse {
        try await send(.PUT, "categories/\(id)") { try $0.content.encode(category) }
    }

    func deleteCategory(_ id: UUID) async throws -> TestingHTTPResponse {
        try await send(.DELETE, "categories/\(id)")
    }

    func categories() async throws -> [CustomCategoryResponse] {
        try await send(.GET, "categories").content.decode(CategoryListResponse.self).categories
    }

    func list(_ query: ExpenseListRequest = ExpenseListRequest()) async throws -> ExpenseListResponse {
        try await answer(to: query).content.decode(ExpenseListResponse.self)
    }

    func answer(to query: ExpenseListRequest) async throws -> TestingHTTPResponse {
        var url = URLComponents()
        url.path = "expenses"
        url.queryItems = query.queryItems
        return try await send(.GET, url.string ?? "")
    }
}

extension Application {
    func signUp(_ email: String) async throws -> Client {
        let response = try await post("accounts", email: email, password: "correct horse")
        return Client(app: self, token: try response.content.decode(SessionResponse.self).token)
    }
}

extension SaveExpenseRequest {
    static func stub(
        title: String = "Lunch", amount: Int = 85_000, categoryID: UUID = ExpenseCategory.food.id,
        day: String = "2026-12-22", location: String = "", notes: String = ""
    ) -> SaveExpenseRequest {
        SaveExpenseRequest(
            title: title, amount: amount, categoryID: categoryID, day: day, location: location, notes: notes)
    }
}

extension SaveCategoryRequest {
    static func stub(
        name: String = "Pets", icon: String = "paw", tint: String = "purple"
    ) -> SaveCategoryRequest {
        SaveCategoryRequest(name: name, icon: icon, tint: tint)
    }
}
