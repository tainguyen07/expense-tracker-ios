import Domain
import Foundation

extension CalendarDay {
    func title(today: CalendarDay) -> String {
        if self == today { return String(localized: "Today") }
        if self == today.advanced(by: -1) { return String(localized: "Yesterday") }

        let style = Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide)
        return noon(in: .current).formatted(isInYear(of: today) ? style : style.year())
    }

    func shortTitle(today: CalendarDay) -> String {
        if self == today { return String(localized: "Today") }

        let style = Date.FormatStyle.dateTime.day().month()
        return noon(in: .current).formatted(isInYear(of: today) ? style : style.year())
    }

    private func isInYear(of other: CalendarDay) -> Bool {
        description.prefix(4) == other.description.prefix(4)
    }

    var date: String {
        noon(in: .current).formatted(.dateTime.day().month().year())
    }
}
