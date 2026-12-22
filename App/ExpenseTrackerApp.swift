import DataLayer
import Domain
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
                repositories: Repositories(
                    expenses: RemoteExpenseRepository(accounts: accounts),
                    categories: RemoteCategoryRepository(accounts: accounts)),
                sample: Self.sample,
                places: CurrentPlaceFinder()
            )
        }
    }

    private static func sample() -> Repositories {
        let store = (try? .example(today: CalendarDay(.now, in: .current))) ?? SampleStore()
        return Repositories(
            expenses: SampleExpenseRepository(store: store),
            categories: SampleCategoryRepository(store: store))
    }
}
