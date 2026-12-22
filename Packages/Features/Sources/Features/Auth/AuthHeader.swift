import SwiftUI

public struct AuthHeader: View {
    private let title: LocalizedStringKey
    private let subtitle: LocalizedStringKey

    public init(title: LocalizedStringKey, subtitle: LocalizedStringKey) {
        self.title = title
        self.subtitle = subtitle
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "wallet.bifold")
                .font(.title)
                .foregroundStyle(.tint)
                .frame(width: 56, height: 56)
                .background(.tint.opacity(0.12), in: .rect(cornerRadius: 17))
                .padding(.bottom, 12)
                .accessibilityHidden(true)
            Text(title)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    AuthHeader(title: "Create your account", subtitle: "Your expenses stay private to you.")
        .padding(24)
}
