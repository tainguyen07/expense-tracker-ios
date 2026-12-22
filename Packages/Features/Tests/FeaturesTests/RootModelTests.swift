import Domain
import Testing

@testable import Features

@MainActor
struct RootModelTests {
    private let account: Account

    init() throws {
        account = Account(email: try #require(EmailAddress("minh@example.com")))
    }

    private func phase(after history: [Account?]) async -> RootModel.Phase {
        await model(after: history).phase
    }

    private func model(after history: [Account?]) async -> RootModel {
        let model = RootModel(accounts: StubAccounts(history: history))
        await model.followAccount()
        return model
    }

    @Test func invitesANewUserToSignUp() async {
        #expect(await phase(after: [nil]) == .signedOut(.signUp))
    }

    @Test func opensTheAppForASignedInUser() async {
        #expect(await phase(after: [account]) == .signedIn(account))
        #expect(await phase(after: [nil, account]) == .signedIn(account))
    }

    @Test func saysSoWhenTheSessionEndsByItself() async {
        #expect(await phase(after: [account, nil]) == .sessionEnded)
    }

    @Test func returnsToSignInAfterSigningOut() async {
        let model = await model(after: [account])

        await model.signOut()
        #expect(model.phase == .signedOut(.signIn))

        await model.followAccount()
        #expect(model.phase == .signedOut(.signIn))
    }
}
