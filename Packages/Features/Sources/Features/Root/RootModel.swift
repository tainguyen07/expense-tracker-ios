import Domain
import Observation

@MainActor
@Observable
final class RootModel {
    enum Phase: Equatable {
        case launching
        case signedOut(AuthModel.Mode)
        case signedIn(Account)
        case sessionEnded
    }

    let accounts: any AccountRepository
    private(set) var phase = Phase.launching

    init(accounts: any AccountRepository) {
        self.accounts = accounts
    }

    func followAccount() async {
        for await account in await accounts.accounts() {
            if let account {
                phase = .signedIn(account)
                continue
            }
            switch phase {
            case .launching: phase = .signedOut(.signUp)
            case .signedIn: phase = .sessionEnded
            case .signedOut, .sessionEnded: break
            }
        }
    }

    func signOut() async {
        phase = .signedOut(.signIn)
        await accounts.signOut()
    }
}
