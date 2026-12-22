import Domain
import Testing

@testable import Features

@MainActor
struct AuthModelTests {
    private func model(
        _ mode: AuthModel.Mode, _ accounts: StubAccounts, email: String = "minh@example.com",
        password: String = "correct horse"
    ) -> AuthModel {
        let model = AuthModel(mode: mode, accounts: accounts)
        model.email = email
        model.password = password
        return model
    }

    @Test func registersANewAccount() async {
        let accounts = StubAccounts()
        let model = model(.signUp, accounts, email: " Minh@Example.com ")

        await model.submit()

        #expect(accounts.calls == [.register(email: "minh@example.com", password: "correct horse")])
        #expect(model.failure == nil)
    }

    @Test func showsEveryInputProblemAtOnceAndSendsNothing() async {
        let accounts = StubAccounts()
        let model = model(.signUp, accounts, email: "minh", password: "short")

        await model.submit()

        #expect(model.emailIsInvalid)
        #expect(model.passwordProblem == .tooShort)
        #expect(accounts.calls.isEmpty)
    }

    @Test func clearsAProblemWhenItsFieldChanges() async {
        let model = model(.signUp, StubAccounts(), email: "minh", password: "short")
        await model.submit()

        model.email = "minh@example.com"
        #expect(!model.emailIsInvalid)
        #expect(model.passwordProblem == .tooShort)

        model.password = "correct horse"
        #expect(model.passwordProblem == nil)
    }

    @Test func asksForAMissingEmail() async {
        let accounts = StubAccounts()
        let model = model(.signIn, accounts, email: "")

        await model.submit()

        #expect(model.emailIsInvalid)
        #expect(accounts.calls.isEmpty)
    }

    @Test func doesNotSendAnEmptyPassword() async {
        let accounts = StubAccounts()

        await model(.signIn, accounts, password: "").submit()

        #expect(accounts.calls.isEmpty)
    }

    @Test func forgetsAFailureWhenTheInputChanges() async {
        let model = model(.signUp, StubAccounts { .emailTaken })

        await model.submit()
        model.email = "linh@example.com"
        #expect(model.failure == nil)

        await model.submit()
        model.password = "another one"
        #expect(model.failure == nil)
    }

    @Test func keepsAProblemWhenAFieldIsSelectedWithoutChanging() async {
        let model = model(.signUp, StubAccounts(), email: "minh", password: "short")
        await model.submit()

        model.email = "minh"
        model.password = "short"

        #expect(model.emailIsInvalid)
        #expect(model.passwordProblem == .tooShort)
    }

    @Test func leavesTheLengthOfAnExistingPasswordToTheServer() async {
        let accounts = StubAccounts()

        await model(.signIn, accounts, password: "short").submit()

        #expect(accounts.calls == [.signIn(email: "minh@example.com", password: "short")])
    }

    @Test func keepsTheInputAfterAFailureSoItCanBeSentAgain() async {
        let accounts = StubAccounts { .serverUnreachable }
        let model = model(.signIn, accounts)

        await model.submit()
        #expect(model.failure == .serverUnreachable)
        #expect(model.email == "minh@example.com")
        #expect(model.password == "correct horse")
        #expect(model.canSubmit)

        await model.submit()
        #expect(accounts.calls.count == 2)
    }

    @Test func goesFromATakenEmailToSignInWithoutTypingAgain() async {
        let model = model(.signUp, StubAccounts { .emailTaken })
        await model.submit()
        #expect(model.failure == .emailTaken)

        model.switchMode()

        #expect(model.mode == .signIn)
        #expect(model.failure == nil)
        #expect(model.email == "minh@example.com")
        #expect(model.password == "correct horse")
    }

    @Test(.timeLimit(.minutes(1))) func sendsOneRequestWhenTheButtonIsTappedTwice() async {
        let (answered, answer) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        let accounts = StubAccounts {
            arrive.finish()
            for await _ in answered {}
            return nil
        }
        let model = model(.signUp, accounts)

        async let first: Void = model.submit()
        for await _ in arrived {}
        #expect(model.isSubmitting)
        #expect(!model.canSubmit)
        await model.submit()
        answer.finish()
        await first

        #expect(accounts.calls.count == 1)
        #expect(!model.isSubmitting)
    }

    @Test(arguments: [("", "correct horse"), ("minh@example.com", "")])
    func waitsForBothFields(email: String, password: String) {
        #expect(!model(.signIn, StubAccounts(), email: email, password: password).canSubmit)
    }
}
