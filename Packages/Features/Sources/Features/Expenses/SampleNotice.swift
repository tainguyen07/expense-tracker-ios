import SwiftUI

struct SampleNotice: View {
    let leave: () async -> Void

    var body: some View {
        AdaptiveStack(spacing: 12) {
            VStack(alignment: .leading) {
                Text("Sample data").fontWeight(.semibold)
                Text("Changes here are not kept.").foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button("Create an Account") {
                Task { await leave() }
            }
            .buttonStyle(.borderless)
            .foregroundStyle(Color.accentColor)
            .fontWeight(.semibold)
        }
        .font(.subheadline)
    }
}

#Preview {
    List { SampleNotice {} }
}
