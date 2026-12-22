import APIContract
import Domain
import Foundation

public actor RemoteAccountRepository: AccountRepository {
    private let api: APIClient
    private let storage: any SessionStorage
    private var session: SessionResponse?
    private var observers: [UUID: AsyncStream<Account?>.Continuation] = [:]

    public init(server: URL, transport: any HTTPTransport, storage: any SessionStorage) {
        api = APIClient(server: server, transport: transport)
        self.storage = storage
        session = storage.load()
    }

    public func accounts() -> AsyncStream<Account?> {
        let (stream, continuation) = AsyncStream.makeStream(of: Account?.self)
        let id = UUID()
        observers[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeObserver(id) }
        }
        continuation.yield(account)
        return stream
    }

    public func register(email: EmailAddress, password: Password) async throws(AccountError) {
        try await startSession(at: "accounts", email: email, password: password.rawValue)
    }

    public func signIn(email: EmailAddress, password: String) async throws(AccountError) {
        try await startSession(at: "sessions", email: email, password: password)
    }

    public func signOut() async {
        guard let token = session?.token else { return }
        replaceSession(with: nil)
        _ = try? await api.send("DELETE", "sessions/current", token: token)
    }

    public func checkSession() async {
        _ = try? await sendSignedIn("GET", "sessions/current")
    }

    func sendSignedIn(
        _ method: String, _ path: String, query: [URLQueryItem] = [], body: Data? = nil
    ) async throws(APIClient.Failure) -> Data {
        guard let token = session?.token else { throw .refused(status: 401) }
        do {
            return try await api.send(method, path, query: query, body: body, token: token)
        } catch {
            if case .refused(status: 401) = error, session?.token == token {
                replaceSession(with: nil)
            }
            throw error
        }
    }

    private var account: Account? {
        session.flatMap { EmailAddress($0.email) }.map(Account.init)
    }

    private func startSession(
        at path: String, email: EmailAddress, password: String
    ) async throws(AccountError) {
        let credentials = CredentialsRequest(email: email.rawValue, password: password)
        do {
            let data = try await api.send("POST", path, body: JSONEncoder().encode(credentials))
            replaceSession(with: try JSONDecoder().decode(SessionResponse.self, from: data))
        } catch APIClient.Failure.unreachable {
            throw .serverUnreachable
        } catch APIClient.Failure.refused(status: 401) {
            throw .wrongCredentials
        } catch APIClient.Failure.refused(status: 409) {
            throw .emailTaken
        } catch {
            throw .unexpectedResponse
        }
    }

    private func replaceSession(with session: SessionResponse?) {
        self.session = session
        if let session {
            storage.save(session)
        } else {
            storage.delete()
        }
        observers.values.forEach { $0.yield(account) }
    }

    private func removeObserver(_ id: UUID) {
        observers[id] = nil
    }
}
