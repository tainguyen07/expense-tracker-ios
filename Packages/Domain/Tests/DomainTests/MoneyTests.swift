import Domain
import Testing

struct MoneyTests {
    @Test func addsUpWithoutRoundingErrors() {
        let tenCents = Money(minorUnits: 10)
        let total = Array(repeating: tenCents, count: 3).reduce(.zero, +)

        #expect(total == Money(minorUnits: 30))
    }

    @Test func ordersByAmount() {
        let amounts = [62_000, 740_000, 85_000].map(Money.init(minorUnits:))

        #expect(amounts.max() == Money(minorUnits: 740_000))
    }
}
