import APIContract

public protocol SessionStorage: Sendable {
    func load() -> SessionResponse?
    func save(_ session: SessionResponse)
    func delete()
}
