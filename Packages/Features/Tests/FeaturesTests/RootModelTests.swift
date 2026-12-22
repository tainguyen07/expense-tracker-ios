import Domain
import Testing

@testable import Features

@MainActor
struct RootModelTests {
    private let account: Account
    private let sample: Expense

    init() throws {
        account = Account(email: try #require(EmailAddress("minh@example.com")))
        sample = try .stub("Lunch", 85_000, on: .monday)
    }

    private func phase(after history: [Account?]) async -> RootModel.Phase {
        await model(after: history).phase
    }

    private func model(after history: [Account?]) async -> RootModel {
        let model = model(following: history)
        await model.followAccount()
        return model
    }

    private func model(following history: [Account?]) -> RootModel {
        RootModel(
            accounts: StubAccounts(history: history), repositories: .stub(.stub()),
            sample: { [sample] in .stub(.stub(sample)) })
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

    @Test func exploresTheSampleUntilTheUserLeavesIt() async throws {
        let model = await model(after: [nil])

        model.explore()
        #expect(model.phase == .exploring)
        #expect(try await expenses(of: model) == [sample])

        model.stopExploring()
        #expect(model.phase == .signedOut(.signUp))
        #expect(try await expenses(of: model).isEmpty)
    }

    @Test func leavesTheSampleWhenTheUserSignsInFromAnotherWindow() async throws {
        let model = model(following: [account])
        model.explore()

        await model.followAccount()

        #expect(model.phase == .signedIn(account))
        #expect(try await expenses(of: model).isEmpty)
    }

    private func expenses(of model: RootModel) async throws -> [Expense] {
        try await model.repositories.expenses.list(ExpenseQuery(), after: nil, limit: 50).expenses
    }
}

extension Repositories {
    fileprivate static func stub(_ list: ExpenseList) -> Repositories {
        Repositories(expenses: StubExpenses { list }, categories: StubCategories())
    }
}
