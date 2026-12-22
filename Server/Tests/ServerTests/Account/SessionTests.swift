import APIContract
import Fluent
import NIOConcurrencyHelpers
import Testing
import Vapor
import VaporTesting

@testable import Server

struct SessionTests {
    private let email = "minh@example.com"
    private let password = "correct horse"

    @Test func registeringSignsTheUserIn() async throws {
        try await withServer { app in
            let response = try await app.post("accounts", email: email, password: password)
            let session = try response.content.decode(SessionResponse.self)

            #expect(session.email == email)
            #expect(try await app.currentSession(token: session.token) == .ok)
        }
    }

    @Test func signsInWithTheRightPassword() async throws {
        try await withServer { app in
            _ = try await app.post("accounts", email: email, password: password)
            let response = try await app.post("sessions", email: "Minh@Example.com", password: password)
            let session = try response.content.decode(SessionResponse.self)

            #expect(response.status == .created)
            #expect(try await app.currentSession(token: session.token) == .ok)
        }
    }

    @Test func answersAWrongPasswordAndAnUnknownEmailTheSameWay() async throws {
        try await withServer { app in
            _ = try await app.post("accounts", email: email, password: password)
            let wrongPassword = try await app.post("sessions", email: email, password: "wrong horse")
            let unknownEmail = try await app.post("sessions", email: "lan@example.com", password: password)

            #expect(wrongPassword.status == .unauthorized)
            #expect(unknownEmail.status == .unauthorized)
            for response in [wrongPassword, unknownEmail] {
                let reason = try response.content.get(String.self, at: "reason")
                #expect(reason == "Email or password is incorrect.")
            }
        }
    }

    @Test func checksAHashForAnUnknownEmailToo() async throws {
        try await withServer { app in
            let hasher = CountingHasher()
            app.passwords.use { _ in hasher }
            _ = try await app.post("sessions", email: "lan@example.com", password: password)

            #expect(hasher.verifications.withLockedValue { $0 } == 1)
        }
    }

    @Test func storesOnlyTheHashOfTheToken() async throws {
        try await withServer { app in
            let response = try await app.post("accounts", email: email, password: password)
            let token = try response.content.decode(SessionResponse.self).token
            let stored = try #require(try await UserSession.query(on: app.db).first())

            #expect(stored.tokenHash != token)
            #expect(stored.tokenHash == UserSession.hash(token))
        }
    }

    @Test func refusesAnExpiredToken() async throws {
        try await withServer { app in
            let response = try await app.post("accounts", email: email, password: password)
            let token = try response.content.decode(SessionResponse.self).token
            let stored = try #require(try await UserSession.query(on: app.db).first())
            stored.expiresAt = Date(timeIntervalSinceNow: -1)
            try await stored.save(on: app.db)

            #expect(try await app.currentSession(token: token) == .unauthorized)
        }
    }

    @Test func signingOutRevokesOnlyThatSession() async throws {
        try await withServer { app in
            _ = try await app.post("accounts", email: email, password: password)
            let phone = try await app.post("sessions", email: email, password: password)
                .content.decode(SessionResponse.self)
            let tablet = try await app.post("sessions", email: email, password: password)
                .content.decode(SessionResponse.self)

            #expect(try await app.currentSession(.DELETE, token: phone.token) == .noContent)
            #expect(try await app.currentSession(token: phone.token) == .unauthorized)
            #expect(try await app.currentSession(token: tablet.token) == .ok)
        }
    }

    @Test func refusesARequestWithoutAToken() async throws {
        try await withServer { app in
            let response = try await app.testing().sendRequest(.GET, "sessions/current")
            #expect(response.status == .unauthorized)
        }
    }
}

private struct CountingHasher: PasswordHasher {
    let verifications = NIOLockedValueBox(0)

    func hash<Password: DataProtocol>(_ password: Password) throws -> [UInt8] { [] }

    func verify<Password: DataProtocol, Digest: DataProtocol>(
        _ password: Password, created digest: Digest
    ) throws -> Bool {
        verifications.withLockedValue { $0 += 1 }
        return false
    }
}

extension Application {
    fileprivate func currentSession(_ method: HTTPMethod = .GET, token: String) async throws -> HTTPStatus {
        let headers = HTTPHeaders([("Authorization", "Bearer \(token)")])
        return try await testing().sendRequest(method, "sessions/current", headers: headers).status
    }
}
