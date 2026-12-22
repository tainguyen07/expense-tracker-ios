import Domain
import SwiftUI

public struct RootView: View {
    @State private var model: RootModel
    @Environment(\.scenePhase) private var scenePhase
    private let expenses: any ExpenseRepository
    private let places: any PlaceFinder

    public init(
        accounts: any AccountRepository, expenses: any ExpenseRepository, places: any PlaceFinder
    ) {
        self.expenses = expenses
        self.places = places
        _model = State(initialValue: RootModel(accounts: accounts))
    }

    public var body: some View {
        Group {
            switch model.phase {
            case .launching:
                Color(.systemGroupedBackground).ignoresSafeArea()
            case .signedOut(let mode):
                AuthView(mode: mode, accounts: model.accounts)
            case .sessionEnded:
                AuthView(mode: .signIn, sessionEnded: true, accounts: model.accounts)
            case .signedIn(let account):
                ExpensesView(
                    account: account, expenses: expenses, places: places, signOut: model.signOut
                )
                .id(account.email)
            }
        }
        .task { await model.followAccount() }
        .task(id: scenePhase) {
            if scenePhase == .active { await model.accounts.checkSession() }
        }
    }
}
