import APIContract
import DataLayer
import Synchronization

final class MemorySessionStorage: SessionStorage {
    private let session: Mutex<SessionResponse?>

    init(_ session: SessionResponse? = nil) {
        self.session = Mutex(session)
    }

    func load() -> SessionResponse? { session.withLock { $0 } }
    func save(_ session: SessionResponse) { self.session.withLock { $0 = session } }
    func delete() { session.withLock { $0 = nil } }
}
