import Domain
import SwiftUI

struct RetryNotice: View {
    let failure: ExpenseError
    let detail: LocalizedStringResource
    let retry: () async -> Void
    @State private var isRetrying = false

    var body: some View {
        AdaptiveStack(spacing: 12) {
            Image(systemName: failure.symbol)
                .accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text(failure.message)
                Text(detail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
        .listRowBackground(Color(.notice))
        .onAppear { AccessibilityNotification.Announcement(String(localized: failure.message)).post() }
    }
}

#Preview {
    List {
        RetryNotice(failure: .serverUnreachable, detail: "Recent changes may be missing below.") {}
    }
}
