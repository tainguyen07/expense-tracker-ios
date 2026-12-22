import Domain
import Foundation
import Testing

@testable import Features

struct AmountInputTests {
    @Test(arguments: [
        ("85|", "0", "850|"),
        ("850|", "0", "8.500|"),
        ("21.000|", "0", "210.000|"),
        ("|", "0", "|"),
        ("|", "007", "7|"),
        ("|", "8a5", "85|"),
        ("|", "5万٣½", "5|"),
        ("|", "1.250.000 ₫", "1.250.000|"),
        ("|", "1.250.000,00 ₫", "1.250.000|"),
        ("|", "1,250,000.5", "1.250.000|"),
        ("999.999.999.999|", "1", "999.999.999.999|"),
        ("99.999.999.999|", "123", "99.999.999.999|"),
        ("|", "1234567890123", "|"),
    ])
    func typingGroupsTheDigits(before: String, typed: String, after: String) {
        #expect(change(before, typing: typed) == after)
    }

    @Test(arguments: [
        ("8|5.000", "1", "81|5.000"),
        ("85.|000", "1", "851.|000"),
        ("|85.000", "1", "1|85.000"),
        ("9|99.999.999.999", "1", "9|99.999.999.999"),
    ])
    func typingInTheMiddleKeepsTheCaretBehindTheNewDigit(before: String, typed: String, after: String) {
        #expect(change(before, typing: typed) == after)
    }

    @Test(arguments: [
        ("210.000|", "21.000|"),
        ("85.|000", "8.|000"),
        ("1|.000", "|"),
        ("5|", "|"),
    ])
    func deletingRemovesTheDigitBeforeTheCaret(before: String, after: String) {
        #expect(change(before, deleting: 1) == after)
    }

    @Test func deletingASelectionRemovesOnlyItsDigits() {
        #expect(change("1.250.000|", deleting: 4) == "1.250|")
    }

    @Test func aNumberThatDoesNotFitLeavesTheSelectionAlone() {
        #expect(change("99.999|", deleting: 3, typing: "12345678901234") == "99.999|")
    }

    private func change(_ before: String, typing typed: String) -> String {
        change(before, deleting: 0, typing: typed)
    }

    private func change(_ before: String, deleting count: Int, typing typed: String = "") -> String {
        let parts = before.split(separator: "|", omittingEmptySubsequences: false)
        let range = NSRange(location: parts[0].count - count, length: count)
        let input = AmountInput(changing: parts.joined(), in: range, to: typed)
        return "\(input.text.prefix(input.caret))|\(input.text.dropFirst(input.caret))"
    }
}
