import Domain
import Foundation
import Testing

struct ExpenseCategoryTests {
    // Saved expenses point at these IDs.
    @Test func builtInCategoriesKeepTheirIDs() {
        #expect(
            ExpenseCategory.builtIn.map { "\($0.id.uuidString.suffix(2)) \($0.name)" } == [
                "01 Food", "02 Transportation", "03 Entertainment", "04 Utilities", "05 Health", "06 Other",
            ]
        )
    }

    @Test func trimsTheName() throws {
        #expect(try category(" Coffee\n").name == "Coffee")
    }

    @Test func refusesANameThatIsMissingOrTooLong() throws {
        #expect(throws: CategoryNameProblem.missing) { try category(" \n") }
        #expect(throws: CategoryNameProblem.tooLong) { try category(String(repeating: "a", count: 31)) }
        #expect(throws: Never.self) { try category(String(repeating: "a", count: 30)) }
    }

    @Test(arguments: ["CÀ PHÊ", "ca\u{300} phe\u{302}"])
    func namesMatchWhateverTheirCaseAndEncoding(_ name: String) throws {
        let key = try category(name).nameKey

        #expect(Array(key.utf8) == Array(try category("Cà phê").nameKey.utf8))
    }

    @Test(arguments: [("STRASSE", "straße"), ("ΟΔΟΣ", "οδος")])
    func namesMatchWhenALetterHasSeveralSmallForms(_ first: String, _ second: String) throws {
        #expect(try category(first).nameKey == category(second).nameKey)
    }

    @Test func namesWithOtherAccentsAreDifferent() throws {
        #expect(try category("Ca").nameKey != category("Cà").nameKey)
    }

    private func category(_ name: String) throws -> ExpenseCategory {
        try ExpenseCategory(id: UUID(), name: name, icon: .cup, tint: .brown)
    }
}
