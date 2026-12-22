import Domain
import SwiftUI

struct AmountField: View {
    @Binding var amount: Money
    let problem: LocalizedStringKey?
    @ScaledMetric(relativeTo: .largeTitle) private var size = 52

    var body: some View {
        VStack(spacing: 4) {
            Text("Amount")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            HStack(spacing: 8) {
                AmountTextField(amount: $amount, fontSize: size)
                Text(verbatim: "₫")
                    .font(.title.bold())
                    .foregroundStyle(Color.secondary)
                    .accessibilityHidden(true)
            }
            if let problem {
                ProblemLabel(problem)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    @Previewable @State var amount = Money(minorUnits: 85_000)
    AmountField(amount: $amount, problem: nil)
}
