import Foundation

struct LocalDate: Hashable, Comparable, Codable {
    let year: Int
    let month: Int
    let day: Int

    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        calendar.firstWeekday = 2
        return calendar
    }

    static func today() -> LocalDate {
        LocalDate(date: Date())
    }

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(date: Date) {
        let parts = LocalDate.calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 1970, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    init?(iso: String) {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }

    var date: Date {
        LocalDate.calendar.date(from: DateComponents(year: year, month: month, day: day)) ?? Date()
    }

    var iso: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    var weekdayIndex: Int {
        let weekday = LocalDate.calendar.component(.weekday, from: date)
        return (weekday + 5) % 7
    }

    func adding(days: Int) -> LocalDate {
        LocalDate(date: LocalDate.calendar.date(byAdding: .day, value: days, to: date) ?? date)
    }

    func days(until other: LocalDate) -> Int {
        LocalDate.calendar.dateComponents([.day], from: date, to: other.date).day ?? 0
    }

    static func < (lhs: LocalDate, rhs: LocalDate) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }
}
