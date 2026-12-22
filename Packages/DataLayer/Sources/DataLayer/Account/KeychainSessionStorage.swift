import APIContract
import Foundation
import OSLog
import Security

public struct KeychainSessionStorage: SessionStorage {
    private let service: String

    public init(service: String) {
        self.service = service
    }

    public func load() -> SessionResponse? {
        var query = item
        query[kSecReturnData] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
            let data = result as? Data
        else { return nil }
        return try? JSONDecoder().decode(SessionResponse.self, from: data)
    }

    public func save(_ session: SessionResponse) {
        delete()
        var attributes = item
        attributes[kSecAttrAccessible] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        attributes[kSecValueData] = try? JSONEncoder().encode(session)
        let status = SecItemAdd(attributes as CFDictionary, nil)
        if status != errSecSuccess {
            Logger(subsystem: service, category: "session").error(
                "The Keychain refused the session: \(status)")
        }
    }

    public func delete() {
        SecItemDelete(item as CFDictionary)
    }

    private var item: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: "session",
        ]
    }
}
