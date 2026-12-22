import DataLayer
import Features
import SwiftUI

@main
struct ExpenseTrackerApp: App {
    private let accounts: RemoteAccountRepository

    init() {
        guard let address = Bundle.main.object(forInfoDictionaryKey: "ServerURL") as? String,
            let server = URL(string: address)
        else { preconditionFailure("Info.plist needs a valid ServerURL") }

        accounts = RemoteAccountRepository(
            server: server,
            transport: URLSession(configuration: .ephemeral),
            storage: KeychainSessionStorage(service: "io.github.tainguyen07.ExpenseTracker")
        )
    }

    var body: some Scene {
        WindowGroup {
            RootView(
                accounts: accounts,
                expenses: RemoteExpenseRepository(accounts: accounts),
                categories: RemoteCategoryRepository(accounts: accounts),
                places: CurrentPlaceFinder()
            )
        }
    }
}
