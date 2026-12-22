import SwiftUI

struct IconTile: View {
    private let symbol: String
    private let color: Color
    @ScaledMetric private var size: CGFloat

    init(symbol: String, color: Color, size: CGFloat) {
        self.symbol = symbol
        self.color = color
        _size = ScaledMetric(wrappedValue: size)
    }

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size / 2.1))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.14), in: .rect(cornerRadius: size / 3.6))
            .accessibilityHidden(true)
    }
}
