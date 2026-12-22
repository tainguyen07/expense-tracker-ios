import SwiftUI

struct AddButton: View {
    let label: LocalizedStringKey
    let add: () -> Void

    var body: some View {
        Button(action: add) {
            Image(systemName: "plus").foregroundStyle(Color(.onAccent))
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.circle)
        .accessibilityLabel(label)
    }
}
