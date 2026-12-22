import Domain
import Foundation

struct AmountInput {
    let amount: Money
    let caret: Int

    var text: String { amount.inputText }

    init(changing text: String, in range: NSRange, to typed: String) {
        let shown = Array(text)
        let isDeletingSeparator =
            typed.isEmpty && range.length == 1 && shown[range.location].digit == nil
        let start = isDeletingSeparator ? max(0, range.location - 1) : range.location
        let before = shown[..<start].compactMap(\.digit)
        let after = shown[(range.location + range.length)...].compactMap(\.digit)
        let room = Self.maximumDigits - before.count - after.count
        let whole = typed.replacing(/[.,]\d{1,2}\D*$/, with: "")
        let inserted = whole.compactMap(\.digit).drop { before.isEmpty && $0 == 0 }
        guard inserted.count <= room else {
            amount = Self.amount(of: shown.compactMap(\.digit))
            caret = range.location + range.length
            return
        }
        amount = Self.amount(of: before + inserted + after)
        caret = Self.caret(in: amount.inputText, digitsBehind: after.count)
    }

    private static let maximumDigits = 12

    private static func amount(of digits: [Int]) -> Money {
        Money(minorUnits: digits.reduce(0) { $0 * 10 + $1 })
    }

    private static func caret(in text: String, digitsBehind: Int) -> Int {
        var remaining = digitsBehind
        var caret = text.count
        for character in text.reversed() where remaining > 0 {
            caret -= 1
            if character.digit != nil { remaining -= 1 }
        }
        return caret
    }
}

extension Character {
    fileprivate var digit: Int? { isASCII ? wholeNumberValue : nil }
}

extension Money {
    var inputText: String { self == .zero ? "" : textWithoutSymbol }
}
