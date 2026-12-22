import SwiftUI

struct ProblemLabel: View {
    private let problem: LocalizedStringKey

    init(_ problem: LocalizedStringKey) {
        self.problem = problem
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Image(systemName: "exclamationmark.circle").accessibilityHidden(true)
            Text(problem)
        }
        .font(.footnote)
        .foregroundStyle(Color(.failure))
    }
}
