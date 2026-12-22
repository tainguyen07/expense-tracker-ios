import SwiftUI

struct SaveButton: View {
    let isSaving: Bool
    let save: () -> Void

    var body: some View {
        Button(action: save) {
            Text("Save")
                .fontWeight(.semibold)
                .foregroundStyle(Color(.onAccent))
                .opacity(isSaving ? 0 : 1)
                .overlay { if isSaving { ProgressView() } }
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .disabled(isSaving)
    }
}
