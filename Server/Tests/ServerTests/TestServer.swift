import APIContract
import FluentSQLiteDriver
import Vapor
import VaporTesting

@testable import Server

func withServer(_ test: (Application) async throws -> Void) async throws {
    try await withApp(
        configure: { try await configure($0, database: .memory, hashingCost: 4) },
        test
    )
}

extension Application {
    func post(_ path: String, email: String, password: String) async throws -> TestingHTTPResponse {
        try await testing().sendRequest(.POST, path) { request in
            try request.content.encode(CredentialsRequest(email: email, password: password))
        }
    }
}
