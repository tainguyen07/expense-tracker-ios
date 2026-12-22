import Foundation

public struct ExpenseCategory: Hashable, Identifiable, Sendable {
    public enum Icon: String, Sendable {
        case forkAndKnife, car, film, bolt, cross, grid
    }

    public enum Tint: String, Sendable {
        case orange, blue, pink, brown, green, gray
    }

    public let id: UUID
    public let name: String
    public let icon: Icon
    public let tint: Tint

    public init(id: UUID, name: String, icon: Icon, tint: Tint) {
        self.id = id
        self.name = name
        self.icon = icon
        self.tint = tint
    }
}

extension ExpenseCategory {
    public static let builtIn = [food, transportation, entertainment, utilities, health, other]

    public static let food = builtIn(1, "Food", .forkAndKnife, .orange)
    public static let transportation = builtIn(2, "Transportation", .car, .blue)
    public static let entertainment = builtIn(3, "Entertainment", .film, .pink)
    public static let utilities = builtIn(4, "Utilities", .bolt, .brown)
    public static let health = builtIn(5, "Health", .cross, .green)
    public static let other = builtIn(6, "Other", .grid, .gray)

    private static func builtIn(
        _ number: UInt8, _ name: String, _ icon: Icon, _ tint: Tint
    ) -> ExpenseCategory {
        let id = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, number))
        return ExpenseCategory(id: id, name: name, icon: icon, tint: tint)
    }
}
