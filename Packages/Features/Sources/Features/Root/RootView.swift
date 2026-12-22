import Domain
import SwiftUI

public struct RootView: View {
    @State private var model: RootModel
    @Environment(\.scenePhase) private var scenePhase
    private let expenses: any ExpenseRepository

    public init(accounts: any AccountRepository, expenses: any ExpenseRepository) {
        self.expenses = expenses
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
                ExpensesView(account: account, expenses: expenses, signOut: model.signOut)
                    .id(account.email)
            }
        }
        .task { await model.followAccount() }
        .task(id: scenePhase) {
            if scenePhase == .active { await model.accounts.checkSession() }
        }
    }
}
