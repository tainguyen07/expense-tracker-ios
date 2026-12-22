import Foundation

public struct CalendarDay: Hashable, Sendable {
    private static let format = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()
    private static let length: TimeInterval = 24 * 60 * 60

    private let daysSince1970: Int

    public init?(_ text: String) {
        guard let start = try? Self.format.parse(text), Self.format.format(start) == text else { return nil }
        self.init(start, in: .gmt)
    }

    public init(_ date: Date, in timeZone: TimeZone) {
        let local = date.timeIntervalSince1970 + TimeInterval(timeZone.secondsFromGMT(for: date))
        self.init(daysSince1970: Int((local / Self.length).rounded(.down)))
    }

    private init(daysSince1970: Int) {
        self.daysSince1970 = daysSince1970
    }

    /// For showing the day or picking it in a calendar. Some days have no midnight, but every day has a noon.
    public func noon(in timeZone: TimeZone) -> Date {
        let noonInGMT = startInGMT + Self.length / 2
        return noonInGMT - TimeInterval(timeZone.secondsFromGMT(for: noonInGMT))
    }

    private var startInGMT: Date {
        Date(timeIntervalSince1970: TimeInterval(daysSince1970) * Self.length)
    }
}

extension CalendarDay: CustomStringConvertible {
    public var description: String {
        Self.format.format(startInGMT)
    }
}

extension CalendarDay: Strideable {
    public func distance(to other: CalendarDay) -> Int {
        other.daysSince1970 - daysSince1970
    }

    public func advanced(by days: Int) -> CalendarDay {
        CalendarDay(daysSince1970: daysSince1970 + days)
    }
}
