import Domain
import Testing

struct EmailAddressTests {
    @Test func ignoresCaseAndSurroundingSpaces() {
        #expect(EmailAddress("  Minh@Example.COM \n")?.rawValue == "minh@example.com")
    }

    @Test(arguments: ["a@b.co", "first.last+tag@mail.example.com", "nguyễn@example.vn"])
    func accepts(_ text: String) {
        #expect(EmailAddress(text) != nil)
    }

    @Test(arguments: [
        "", "   ", "plain", "@example.com", "minh@", "minh@example", "minh@.com", "minh@example.",
        "minh@a..b", "a@b@example.com", "mi nh@example.com",
    ])
    func rejects(_ text: String) {
        #expect(EmailAddress(text) == nil)
    }

    @Test func rejectsAnAddressLongerThanMailServersAccept() {
        let domain = "@example.com"
        #expect(EmailAddress(String(repeating: "a", count: 254 - domain.count) + domain) != nil)
        #expect(EmailAddress(String(repeating: "a", count: 255 - domain.count) + domain) == nil)
    }
}
