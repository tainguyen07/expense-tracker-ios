import Domain
import Foundation

extension Money {
    private static let locale = Locale(identifier: "vi_VN")

    var text: String {
        minorUnits.formatted(.currency(code: "VND").locale(Self.locale))
    }

    var textWithoutSymbol: String {
        minorUnits.formatted(.number.locale(Self.locale))
    }
}
