import Domain
import SwiftUI

public struct RootView: View {
    @State private var model: RootModel
    @Environment(\.scenePhase) private var scenePhase

    public init(accounts: any AccountRepository) {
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
                ExpensesView(account: account, signOut: model.signOut)
            }
        }
        .task { await model.followAccount() }
        .task(id: scenePhase) {
            if scenePhase == .active { await model.accounts.checkSession() }
        }
    }
}
