import Domain
import SwiftUI

public struct RootView: View {
    @State private var model: RootModel
    @Environment(\.scenePhase) private var scenePhase
    private let places: any PlaceFinder

    public init(
        accounts: any AccountRepository, repositories: Repositories,
        sample: @escaping () -> Repositories, places: any PlaceFinder
    ) {
        self.places = places
        _model = State(
            initialValue: RootModel(accounts: accounts, repositories: repositories, sample: sample))
    }

    public var body: some View {
        Group {
            switch model.phase {
            case .launching:
                Color(.systemGroupedBackground).ignoresSafeArea()
            case .signedOut(let mode):
                AuthView(mode: mode, accounts: model.accounts, explore: model.explore)
            case .sessionEnded:
                AuthView(
                    mode: .signIn, sessionEnded: true, accounts: model.accounts, explore: model.explore)
            case .signedIn(let account):
                ExpensesView(
                    account: account, repositories: model.repositories, places: places,
                    leave: model.signOut
                )
                .id(account.email)
            case .exploring:
                ExpensesView(
                    account: nil, repositories: model.repositories, places: places,
                    leave: model.stopExploring)
            }
        }
        .task { await model.followAccount() }
        .task(id: scenePhase) {
            if scenePhase == .active { await model.accounts.checkSession() }
        }
    }
}
