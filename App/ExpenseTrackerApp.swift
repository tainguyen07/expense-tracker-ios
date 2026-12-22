import Features
import SwiftUI

@main
struct ExpenseTrackerApp: App {
    var body: some Scene {
        WindowGroup {
            ScrollView {
                AuthHeader(title: "Expense Tracker", subtitle: "Your expenses stay private to you.")
                    .padding(24)
            }
            .background(Color(.systemGroupedBackground))
        }
    }
}
