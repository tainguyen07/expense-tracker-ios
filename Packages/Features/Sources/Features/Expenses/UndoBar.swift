import SwiftUI

struct UndoBar: View {
    let undo: () -> Void
    let expire: () -> Void
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    var body: some View {
        AdaptiveStack {
            Text("Expense deleted").frame(maxWidth: .infinity, alignment: .leading)
            Button("Undo", action: undo)
                .fontWeight(.bold)
                .foregroundStyle(Color(.undo))
                .padding(.vertical, 12)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 4)
        .background(Color(.undoBar), in: .rect(cornerRadius: 18))
        .frame(maxWidth: 480)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .onAppear { AccessibilityNotification.Announcement(String(localized: "Expense deleted")).post() }
        .task(id: isVoiceOverOn) {
            guard !isVoiceOverOn else { return }
            do {
                try await Task.sleep(for: .seconds(8))
                expire()
            } catch {}
        }
    }
}

#Preview {
    UndoBar(undo: {}, expire: {})
}
