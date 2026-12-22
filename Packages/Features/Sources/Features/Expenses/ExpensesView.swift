import Domain
import SwiftUI

struct ExpensesView: View {
    let account: Account
    let signOut: () async -> Void

    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "No Expenses Yet",
                systemImage: "tray",
                description: Text("Expenses you add will show up here.")
            )
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Expenses")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { accountMenu }
            }
        }
    }

    private var accountMenu: some View {
        Menu("Account", systemImage: "person") {
            Section(account.email.rawValue) {
                Button("Sign Out", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                    Task { await signOut() }
                }
            }
        }
    }
}
