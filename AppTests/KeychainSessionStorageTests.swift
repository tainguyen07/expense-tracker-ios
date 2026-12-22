import APIContract
import DataLayer
import Foundation
import Testing

struct KeychainSessionStorageTests {
    @Test func keepsOnlyTheLatestSessionUntilItIsDeleted() {
        let service = "tests.\(UUID())"
        let storage = KeychainSessionStorage(service: service)
        defer { storage.delete() }
        #expect(storage.load() == nil)

        storage.save(SessionResponse(token: "first", email: "minh@example.com"))
        storage.save(SessionResponse(token: "second", email: "minh@example.com"))
        #expect(KeychainSessionStorage(service: service).load()?.token == "second")

        storage.delete()
        #expect(storage.load() == nil)
    }
}
