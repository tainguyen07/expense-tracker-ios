import Fluent
import Testing
import Vapor

@testable import Server

struct RegistrationTests {
    @Test func storesTheAccountWithAHashInsteadOfThePassword() async throws {
        let password = "correct horse"
        try await withServer { app in
            let response = try await app.post("accounts", email: " Minh@Example.com ", password: password)

            #expect(response.status == .created)
            let users = try await User.query(on: app.db).all()
            #expect(users.map(\.email) == ["minh@example.com"])
            let hash = try #require(users.first?.passwordHash)
            #expect(!hash.contains(password))
            #expect(try Bcrypt.verify(password, created: hash))
        }
    }

    @Test func refusesASecondAccountWithTheSameEmail() async throws {
        try await withServer { app in
            _ = try await app.post("accounts", email: "minh@example.com", password: "correct horse")
            let second = try await app.post("accounts", email: "MINH@example.com", password: "another one")

            #expect(second.status == .conflict)
            #expect(try await User.query(on: app.db).count() == 1)
        }
    }

    @Test func createsOneAccountWhenTwoRequestsArriveTogether() async throws {
        try await withServer { app in
            async let first = app.post("accounts", email: "minh@example.com", password: "correct horse")
            async let second = app.post("accounts", email: "minh@example.com", password: "correct horse")
            let statuses = try await [first.status.code, second.status.code]

            #expect(statuses.sorted() == [201, 409])
            #expect(try await User.query(on: app.db).count() == 1)
        }
    }

    @Test func createsNoAccountWhenTheSessionCannotStart() async throws {
        try await withServer { app in
            try await app.db.schema(UserSession.schema).delete()

            let response = try await app.post(
                "accounts", email: "minh@example.com", password: "correct horse")

            #expect(response.status == .internalServerError)
            #expect(try await User.query(on: app.db).count() == 0)
        }
    }

    @Test(arguments: [
        ("not an email", "correct horse"),
        ("minh@example.com", "short"),
        ("minh@example.com", String(repeating: "a", count: 73)),
    ])
    func refusesInvalidInput(email: String, password: String) async throws {
        try await withServer { app in
            let response = try await app.post("accounts", email: email, password: password)

            #expect(response.status == .unprocessableEntity)
            #expect(try await User.query(on: app.db).count() == 0)
        }
    }
}
