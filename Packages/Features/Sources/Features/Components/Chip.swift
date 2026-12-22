import SwiftUI

struct Chip: View {
    let title: String
    let isChosen: Bool
    let choose: () -> Void

    var body: some View {
        Button(action: choose) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(isChosen ? Color(.onAccent) : Color.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    isChosen ? Color.accentColor : Color(.secondarySystemGroupedBackground), in: .capsule
                )
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
