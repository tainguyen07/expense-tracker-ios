public struct Password: Equatable, Sendable {
    public enum Problem: Error {
        case tooShort
        case tooLong
    }

    public static let minimumLength = 8
    // Bcrypt ignores every byte after the 72nd.
    public static let maximumByteCount = 72

    public let rawValue: String

    public init(_ text: String) throws(Problem) {
        guard text.count >= Self.minimumLength else { throw .tooShort }
        guard text.utf8.count <= Self.maximumByteCount else { throw .tooLong }
        rawValue = text
    }
}
