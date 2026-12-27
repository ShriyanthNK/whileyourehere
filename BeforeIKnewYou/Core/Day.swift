import Foundation

/// A calendar day with no time or zone attached. Stored as days since 1 January 1970.
struct LocalDay: Hashable, Comparable, Codable {
    var number: Int

    init(number: Int) { self.number = number }

    init(year: Int, month: Int, day: Int) {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let mp = (month + 9) % 12
        let doy = (153 * mp + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        number = era * 146097 + doe - 719468
    }

    init(_ date: Date, in zone: TimeZone) {
        let parts = LocalDay.calendar(zone).dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year!, month: parts.month!, day: parts.day!)
    }

    static func calendar(_ zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    var parts: (year: Int, month: Int, day: Int) {
        let z = number + 719468
        let era = (z >= 0 ? z : z - 146096) / 146097
        let doe = z - era * 146097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        return (yoe + era * 400 + (m <= 2 ? 1 : 0), m, d)
    }

    /// 1 is Sunday, 7 is Saturday, like `Calendar`.
    var weekday: Int { (((number + 4) % 7) + 7) % 7 + 1 }
    var monthKey: Int { parts.year * 12 + parts.month }

    func adding(_ days: Int) -> LocalDay { LocalDay(number: number + days) }
    static func < (a: LocalDay, b: LocalDay) -> Bool { a.number < b.number }
    static func - (a: LocalDay, b: LocalDay) -> Int { a.number - b.number }

    func date(hour: Int, in zone: TimeZone) -> Date {
        let p = parts
        let components = DateComponents(year: p.year, month: p.month, day: p.day, hour: hour)
        return LocalDay.calendar(zone).date(from: components)!
    }

    static let weekdayNames = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    static let monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    var weekdayName: String { LocalDay.weekdayNames[weekday - 1] }
    var short: String { "\(LocalDay.monthNames[parts.month - 1]) \(parts.day)" }
}

/// The injected clock. Rules never read the system time themselves.
struct AppClock {
    var now: () -> Date
    var zone: () -> TimeZone

    var today: LocalDay { LocalDay(now(), in: zone()) }

    static let system = AppClock(now: { Date.now }, zone: { TimeZone.autoupdatingCurrent })
    static func fixed(_ date: Date, zone: TimeZone = .current) -> AppClock {
        AppClock(now: { date }, zone: { zone })
    }
}

/// The injected random source.
final class RandomSource: RandomNumberGenerator {
    private var generator: any RandomNumberGenerator
    init(_ generator: any RandomNumberGenerator = SystemRandomNumberGenerator()) { self.generator = generator }
    func next() -> UInt64 { generator.next() }
    func pick<T>(_ items: [T]) -> T? {
        var generator = self
        return items.randomElement(using: &generator)
    }
    func chance(_ numerator: Int, of denominator: Int) -> Bool { Int(next() % UInt64(denominator)) < numerator }
}

/// Repeatable numbers for tests and screenshots (SplitMix64).
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
