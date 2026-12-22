import SwiftUI

struct FailureBanner<Action: View>: View {
    let message: LocalizedStringResource
    @ViewBuilder let action: Action

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text(message)
            } icon: {
                Image(systemName: "exclamationmark.circle")
            }
            action.fontWeight(.semibold)
        }
        .font(.subheadline)
        .foregroundStyle(Color(.failure))
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.failure).opacity(0.12), in: .rect(cornerRadius: 14))
        .onAppear { AccessibilityNotification.Announcement(String(localized: message)).post() }
    }
}

#Preview {
    FailureBanner(message: "This email already has an account.") {
        Button("Sign In Instead") {}
    }
    .padding(24)
}
