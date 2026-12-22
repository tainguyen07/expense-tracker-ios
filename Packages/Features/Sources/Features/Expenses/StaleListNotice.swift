import Domain
import SwiftUI

struct StaleListNotice: View {
    let failure: ExpenseError
    let retry: () async -> Void
    @State private var isRetrying = false

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: failure.symbol)
                .accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text(failure.message)
                Text("Recent changes may be missing below.")
            }
            Spacer(minLength: 0)
            Button("Retry") {
                Task {
                    isRetrying = true
                    await retry()
                    isRetrying = false
                }
            }
            .opacity(isRetrying ? 0 : 1)
            .overlay { if isRetrying { ProgressView() } }
            .disabled(isRetrying)
            .buttonStyle(.borderless)
            .foregroundStyle(Color.accentColor)
            .fontWeight(.semibold)
        }
        .font(.subheadline)
        .foregroundStyle(Color(.onNotice))
        .onAppear { AccessibilityNotification.Announcement(String(localized: failure.message)).post() }
    }
}

#Preview {
    List {
        StaleListNotice(failure: .serverUnreachable) {}
            .listRowBackground(Color(.notice))
    }
}
