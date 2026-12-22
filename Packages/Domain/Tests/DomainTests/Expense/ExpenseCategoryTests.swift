import Domain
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
}
