import Foundation

public enum CategoryNameProblem: Error {
    case missing
    case tooLong
}

public struct ExpenseCategory: Hashable, Identifiable, Sendable {
    public enum Icon: String, CaseIterable, Sendable {
        case cup, paw, forkAndKnife, car, film, bolt, cross, tag, receipt, wallet, location, grid
    }

    public enum Tint: String, Sendable {
        case brown, orange, green, blue, purple, pink, gray
    }

    public static let maximumNameLength = 30

    public let id: UUID
    public let name: String
    public let icon: Icon
    public let tint: Tint

    public init(id: UUID, name: String, icon: Icon, tint: Tint) throws(CategoryNameProblem) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw .missing }
        guard name.count <= Self.maximumNameLength else { throw .tooLong }
        self.id = id
        self.name = name
        self.icon = icon
        self.tint = tint
    }

    private init(builtIn number: UInt8, _ name: String, _ icon: Icon, _ tint: Tint) {
        id = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, number))
        self.name = name
        self.icon = icon
        self.tint = tint
    }

    /// The same for two names that differ only in case.
    public var nameKey: String {
        name.folding(options: .caseInsensitive, locale: nil).precomposedStringWithCanonicalMapping
    }
}

extension ExpenseCategory {
    public static let builtIn = [food, transportation, entertainment, utilities, health, other]

    public static let food = ExpenseCategory(builtIn: 1, "Food", .forkAndKnife, .orange)
    public static let transportation = ExpenseCategory(builtIn: 2, "Transportation", .car, .blue)
    public static let entertainment = ExpenseCategory(builtIn: 3, "Entertainment", .film, .pink)
    public static let utilities = ExpenseCategory(builtIn: 4, "Utilities", .bolt, .brown)
    public static let health = ExpenseCategory(builtIn: 5, "Health", .cross, .green)
    public static let other = ExpenseCategory(builtIn: 6, "Other", .grid, .gray)
}
