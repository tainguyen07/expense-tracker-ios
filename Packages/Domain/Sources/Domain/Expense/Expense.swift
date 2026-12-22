import Foundation

public struct ExpenseProblems: OptionSet, Error {
    public static let titleMissing = ExpenseProblems(rawValue: 1 << 0)
    public static let titleTooLong = ExpenseProblems(rawValue: 1 << 1)
    public static let amountMissing = ExpenseProblems(rawValue: 1 << 2)
    public static let amountTooLarge = ExpenseProblems(rawValue: 1 << 3)
    public static let locationTooLong = ExpenseProblems(rawValue: 1 << 4)
    public static let notesTooLong = ExpenseProblems(rawValue: 1 << 5)

    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }
}

public struct Expense: Hashable, Identifiable, Sendable {
    public static let maximumAmount = Money(minorUnits: 999_999_999_999)
    public static let maximumTitleLength = 100
    public static let maximumLocationLength = 100
    public static let maximumNotesLength = 1_000

    public let id: UUID
    public let title: String
    public let amount: Money
    public private(set) var category: ExpenseCategory
    public let day: CalendarDay
    public let location: String
    public let notes: String

    public init(
        id: UUID,
        title: String,
        amount: Money,
        category: ExpenseCategory,
        day: CalendarDay,
        location: String = "",
        notes: String = ""
    ) throws(ExpenseProblems) {
        self.id = id
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.amount = amount
        self.category = category
        self.day = day
        self.location = location.trimmingCharacters(in: .whitespacesAndNewlines)
        self.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        var problems: ExpenseProblems = []
        if self.title.isEmpty { problems.insert(.titleMissing) }
        if self.title.count > Self.maximumTitleLength { problems.insert(.titleTooLong) }
        if amount <= .zero { problems.insert(.amountMissing) }
        if amount > Self.maximumAmount { problems.insert(.amountTooLarge) }
        if self.location.count > Self.maximumLocationLength { problems.insert(.locationTooLong) }
        if self.notes.count > Self.maximumNotesLength { problems.insert(.notesTooLong) }
        guard problems.isEmpty else { throw problems }
    }

    public func moved(to category: ExpenseCategory) -> Expense {
        var moved = self
        moved.category = category
        return moved
    }
}
