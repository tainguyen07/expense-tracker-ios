import SwiftUI

struct FormField<Content: View>: View {
    let label: LocalizedStringKey
    let problem: LocalizedStringKey?
    let select: () -> Void
    @ViewBuilder let content: Content
    @ScaledMetric private var minHeight = 52

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .accessibilityHidden(true)
            content
                .padding(.horizontal, 16)
                .frame(minHeight: minHeight)
                .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
                .overlay {
                    if problem != nil {
                        RoundedRectangle(cornerRadius: 14).strokeBorder(Color(.failure), lineWidth: 1.5)
                    }
                }
                .contentShape(.rect)
                .onTapGesture(perform: select)
            if let problem {
                Label(problem, systemImage: "exclamationmark.circle")
                    .font(.footnote)
                    .foregroundStyle(Color(.failure))
            }
        }
    }
}

#Preview {
    FormField(label: "Email", problem: "Enter a complete email address", select: {}) {
        TextField("Email", text: .constant("minh"))
    }
    .padding(24)
    .background(Color(.systemGroupedBackground))
}
