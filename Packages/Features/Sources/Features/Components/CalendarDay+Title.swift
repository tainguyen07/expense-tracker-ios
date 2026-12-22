import Domain
import Foundation

extension CalendarDay {
    func title(today: CalendarDay) -> String {
        if self == today { return String(localized: "Today") }
        if self == today.advanced(by: -1) { return String(localized: "Yesterday") }

        let isThisYear = description.prefix(4) == today.description.prefix(4)
        let style = Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide)
        return noon(in: .current).formatted(isThisYear ? style : style.year())
    }

    var date: String {
        noon(in: .current).formatted(.dateTime.day().month().year())
    }
}
