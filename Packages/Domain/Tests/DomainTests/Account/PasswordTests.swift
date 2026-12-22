import Domain
import Testing

struct PasswordTests {
    @Test func needsEightCharacters() throws {
        #expect(throws: Password.Problem.tooShort) { try Password("1234567") }
        #expect(try Password("12345678").rawValue == "12345678")
    }

    @Test func countsCharactersAsTheUserSeesThem() {
        #expect(throws: Password.Problem.tooShort) { try Password("👨‍👩‍👧‍👦👨‍👩‍👧‍👦") }
    }

    @Test func keepsSpacesBecauseTheyArePartOfThePassword() throws {
        #expect(try Password(" 123456 ").rawValue == " 123456 ")
    }

    @Test func rejectsWhatTheHashWouldCutOff() throws {
        _ = try Password(String(repeating: "a", count: 72))
        #expect(throws: Password.Problem.tooLong) { try Password(String(repeating: "a", count: 73)) }
        #expect(throws: Password.Problem.tooLong) { try Password(String(repeating: "ế", count: 25)) }
    }
}
