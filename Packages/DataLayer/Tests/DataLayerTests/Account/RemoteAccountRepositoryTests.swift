import APIContract
import DataLayer
import Domain
import Foundation
import Testing

struct RemoteAccountRepositoryTests {
    private let session = SessionResponse(token: "secret", email: "minh@example.com")
    private let sessionBody = #"{"token":"secret","email":"minh@example.com"}"#
    private let email: EmailAddress
    private let password: Password

    init() throws {
        email = try #require(EmailAddress("minh@example.com"))
        password = try Password("correct horse")
    }

    private func repository(_ server: StubServer, _ storage: MemorySessionStorage) throws
        -> RemoteAccountRepository
    {
        let url = try #require(URL(string: "http://localhost:8080"))
        return RemoteAccountRepository(server: url, transport: server, storage: storage)
    }

    private func current(_ repository: RemoteAccountRepository) async -> Account? {
        await repository.accounts().first { _ in true } ?? nil
    }

    @Test func registeringSignsInAndKeepsTheSession() async throws {
        let server = StubServer(.status(201, body: sessionBody))
        let storage = MemorySessionStorage()
        let repository = try repository(server, storage)

        try await repository.register(email: email, password: password)

        #expect(await current(repository) == Account(email: email))
        #expect(storage.load()?.token == "secret")
        let request = try #require(server.requests.first)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/accounts")
        let sent = try JSONDecoder().decode(CredentialsRequest.self, from: #require(request.httpBody))
        #expect(sent.email == "minh@example.com")
        #expect(sent.password == "correct horse")
    }

    @Test func signingInAsksForASession() async throws {
        let server = StubServer(.status(201, body: sessionBody))
        let repository = try repository(server, MemorySessionStorage())

        try await repository.signIn(email: email, password: "correct horse")

        #expect(await current(repository) == Account(email: email))
        #expect(server.requests.first?.url?.path() == "/sessions")
    }

    @Test func restoresTheAccountFromTheLastRun() async throws {
        let repository = try repository(StubServer(.offline), MemorySessionStorage(session))

        #expect(await current(repository) == Account(email: email))
    }

    @Test func tellsATakenEmailApartFromOtherFailures() async throws {
        let repository = try repository(StubServer(.status(409)), MemorySessionStorage())

        await #expect(throws: AccountError.emailTaken) {
            try await repository.register(email: email, password: password)
        }
    }

    @Test(arguments: [
        (StubServer.Answer.status(401), AccountError.wrongCredentials),
        (.offline, .serverUnreachable),
        (.status(500), .unexpectedResponse),
        (.status(201, body: "not json"), .unexpectedResponse),
    ])
    func explainsWhySignInFailed(answer: StubServer.Answer, expected: AccountError) async throws {
        let storage = MemorySessionStorage()
        let repository = try repository(StubServer(answer), storage)

        await #expect(throws: expected) {
            try await repository.signIn(email: email, password: "correct horse")
        }
        #expect(storage.load() == nil)
    }

    @Test(arguments: [StubServer.Answer.status(204), .offline])
    func signsOutEvenWithoutANetwork(answer: StubServer.Answer) async throws {
        let server = StubServer(answer)
        let storage = MemorySessionStorage(session)
        let repository = try repository(server, storage)

        await repository.signOut()

        #expect(await current(repository) == nil)
        #expect(storage.load() == nil)
        let request = try #require(server.requests.first)
        #expect(request.httpMethod == "DELETE")
        #expect(request.url?.path() == "/sessions/current")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer secret")
    }

    @Test(.timeLimit(.minutes(1))) func signsOutBeforeTheServerAnswers() async throws {
        let (answered, answer) = AsyncStream.makeStream(of: Void.self)
        let server = StubServer { _ in
            for await _ in answered {}
            return .status(204)
        }
        let repository = try repository(server, MemorySessionStorage(session))
        var changes = await repository.accounts().makeAsyncIterator()
        #expect(await changes.next() == Account(email: email))

        async let signingOut: Void = repository.signOut()
        #expect(await changes.next() == .some(nil))
        answer.finish()
        await signingOut
    }

    @Test func givesUpOnASilentServerWithinSeconds() async throws {
        let server = StubServer(.offline)
        let repository = try repository(server, MemorySessionStorage())

        await #expect(throws: AccountError.serverUnreachable) {
            try await repository.signIn(email: email, password: "correct horse")
        }

        #expect(try #require(server.requests.first).timeoutInterval <= 15)
    }

    @Test func endsASessionTheServerNoLongerAccepts() async throws {
        let storage = MemorySessionStorage(session)
        let repository = try repository(StubServer(.status(401)), storage)

        await repository.checkSession()

        #expect(await current(repository) == nil)
        #expect(storage.load() == nil)
    }

    @Test(.timeLimit(.minutes(1))) func keepsANewSessionWhenTheOldOneIsRefusedLate() async throws {
        let (refusal, refuse) = AsyncStream.makeStream(of: Void.self)
        let (check, checkArrived) = AsyncStream.makeStream(of: Void.self)
        let newSession = #"{"token":"new","email":"minh@example.com"}"#
        let server = StubServer { request in
            guard request.httpMethod == "GET" else { return .status(201, body: newSession) }
            checkArrived.finish()
            for await _ in refusal {}
            return .status(401)
        }
        let storage = MemorySessionStorage(session)
        let repository = try repository(server, storage)

        async let checking: Void = repository.checkSession()
        for await _ in check {}
        try await repository.signIn(email: email, password: "correct horse")
        refuse.finish()
        await checking

        #expect(await current(repository) == Account(email: email))
        #expect(storage.load()?.token == "new")
    }

    @Test(arguments: [StubServer.Answer.offline, .status(500), .status(200)])
    func keepsTheSessionWhenTheServerDoesNotRefuseIt(answer: StubServer.Answer) async throws {
        let storage = MemorySessionStorage(session)
        let repository = try repository(StubServer(answer), storage)

        await repository.checkSession()

        #expect(await current(repository) == Account(email: email))
    }

    @Test(.timeLimit(.minutes(1))) func reportsEveryChangeToAnOpenScreen() async throws {
        let server = StubServer(.status(201, body: sessionBody))
        let repository = try repository(server, MemorySessionStorage())
        var changes = await repository.accounts().makeAsyncIterator()

        #expect(await changes.next() == .some(nil))
        try await repository.signIn(email: email, password: "correct horse")
        #expect(await changes.next() == Account(email: email))
        await repository.signOut()
        #expect(await changes.next() == .some(nil))
    }
}
