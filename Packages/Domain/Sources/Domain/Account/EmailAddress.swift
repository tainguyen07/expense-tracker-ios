import Foundation

public struct EmailAddress: Hashable, Sendable {
    public static let maximumLength = 254

    public let rawValue: String

    public init?(_ text: String) {
        let address = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let parts = address.split(separator: "@", omittingEmptySubsequences: false)
        guard address.count <= Self.maximumLength,
            !address.contains(where: \.isWhitespace),
            parts.count == 2, !parts[0].isEmpty
        else { return nil }

        let labels = parts[1].split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2, !labels.contains(where: \.isEmpty) else { return nil }
        rawValue = address
    }
}
