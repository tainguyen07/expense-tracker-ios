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
        case exploring
    }

    let accounts: any AccountRepository
    private(set) var phase = Phase.launching
    private(set) var repositories: Repositories

    private let remote: Repositories
    private let sample: () -> Repositories

    init(
        accounts: any AccountRepository, repositories: Repositories,
        sample: @escaping () -> Repositories
    ) {
        self.accounts = accounts
        self.repositories = repositories
        self.sample = sample
        remote = repositories
    }

    func followAccount() async {
        for await account in await accounts.accounts() {
            if let account {
                repositories = remote
                phase = .signedIn(account)
                continue
            }
            switch phase {
            case .launching: phase = .signedOut(.signUp)
            case .signedIn: phase = .sessionEnded
            case .signedOut, .sessionEnded, .exploring: break
            }
        }
    }

    func explore() {
        repositories = sample()
        phase = .exploring
    }

    func stopExploring() {
        repositories = remote
        phase = .signedOut(.signUp)
    }

    func signOut() async {
        phase = .signedOut(.signIn)
        await accounts.signOut()
    }
}
