import Foundation

enum Format {
    static let polish = Locale(identifier: "pl_PL")

    private static func numberFormatter(minFraction: Int, maxFraction: Int) -> NumberFormatter {
        let formatter = NumberFormatter()
        formatter.locale = polish
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = minFraction
        formatter.maximumFractionDigits = maxFraction
        return formatter
    }

    private static let integerFormatter = numberFormatter(minFraction: 0, maxFraction: 0)
    private static let avgFormatter = numberFormatter(minFraction: 0, maxFraction: 2)

    private static func dateFormatter(_ pattern: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = polish
        formatter.timeZone = .current
        formatter.dateFormat = pattern
        return formatter
    }

    private static let shortDateFormatter = dateFormatter("d MMM")
    private static let shortDateYearFormatter = dateFormatter("d MMM yyyy")
    private static let dateTimeFormatter = dateFormatter("d MMM, HH:mm")
    private static let timeFormatter = dateFormatter("HH:mm")

    private static let weekdayShortNames = ["pn", "wt", "śr", "cz", "pt", "sb", "nd"]
    private static let weekdayFullNames = ["poniedziałek", "wtorek", "środa", "czwartek", "piątek", "sobota", "niedziela"]

    static var weekdayShortLabels: [String] { weekdayShortNames }

    static func price(cents: Int) -> String {
        let formatter = numberFormatter(minFraction: cents % 100 == 0 ? 0 : 2, maxFraction: 2)
        let value = formatter.string(from: NSNumber(value: Double(cents) / 100)) ?? "\(cents / 100)"
        return "\(value) zł"
    }

    static func price(_ amount: Decimal, currencyCode: String) -> String {
        let formatter = NumberFormatter()
        formatter.locale = polish
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        let rounded = NSDecimalNumber(decimal: amount).doubleValue
        if rounded.rounded() == rounded { formatter.minimumFractionDigits = 0 }
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSDecimalNumber(decimal: amount)) ?? "\(amount) \(currencyCode)"
    }

    static func count(_ value: Int) -> String {
        integerFormatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func daysRemaining(_ days: Int) -> String {
        days <= 0 ? "<1" : count(days)
    }

    static func daysLabel(_ days: Int) -> String {
        days <= 1 ? "dzień do końca pakietu" : "dni do końca pakietu"
    }

    static func lastScan(epochSeconds: Int64, now: Date) -> String {
        let moment = Date(timeIntervalSince1970: TimeInterval(epochSeconds))
        let minutes = max(Int(now.timeIntervalSince(moment)), 0) / 60
        let daysAgo = LocalDate(date: moment).days(until: LocalDate(date: now))
        if minutes < 1 { return "przed chwilą" }
        if minutes < 60 { return "\(minutes) min temu" }
        if daysAgo == 0 { return "\(minutes / 60) godz. temu" }
        if daysAgo == 1 { return "wczoraj, \(timeFormatter.string(from: moment))" }
        return dateTimeFormatter.string(from: moment)
    }

    static func syncedAgo(_ syncedAt: Date, now: Date) -> String {
        let minutes = max(Int(now.timeIntervalSince(syncedAt)), 0) / 60
        if minutes < 1 { return "przed chwilą" }
        if minutes < 60 { return "\(minutes) min temu" }
        if minutes < 24 * 60 { return "\(minutes / 60) godz. temu" }
        return dateTimeFormatter.string(from: syncedAt)
    }

    static func trend(current: Int, previous: Int) -> String? {
        if previous == 0 && current == 0 { return nil }
        if previous == 0 { return "nowe" }
        if current == previous { return "bez zmian" }
        let percent = Int((Double(current - previous) * 100 / Double(previous)).rounded())
        return percent > 0 ? "+\(percent)%" : "\(percent)%"
    }

    static func weekdayShort(_ isoDate: String) -> String {
        guard let date = LocalDate(iso: isoDate) else { return "" }
        return weekdayShortNames[date.weekdayIndex]
    }

    static func shortDate(_ isoDate: String) -> String {
        guard let date = LocalDate(iso: isoDate) else { return isoDate }
        return shortDateFormatter.string(from: date.date)
    }

    static func shortDate(_ date: LocalDate) -> String {
        shortDateFormatter.string(from: date.date)
    }

    static func brelokTitle(label: String, number: Int) -> String {
        label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Brelok \(number)" : label
    }

    static func shortUid(_ uid: String) -> String {
        uid.count > 10 ? "…" + String(uid.suffix(6)) : uid
    }

    static func scansWord(_ count: Int) -> String {
        if count == 1 { return "skan" }
        if (2...4).contains(count % 10) && !(12...14).contains(count % 100) { return "skany" }
        return "skanów"
    }

    static func weekdayFull(_ index: Int) -> String {
        weekdayFullNames.indices.contains(index) ? weekdayFullNames[index] : ""
    }

    static func hourRange(_ hour: Int) -> String {
        "\(hour):00–\((hour + 1) % 24):00"
    }

    static func dayLabel(_ isoDate: String) -> String {
        "\(weekdayShort(isoDate)), \(shortDate(isoDate))"
    }

    static func range(from fromIso: String, to toIso: String) -> String {
        let to = LocalDate(iso: toIso).map { shortDateYearFormatter.string(from: $0.date) } ?? toIso
        if fromIso == toIso { return to }
        return "\(shortDate(fromIso)) – \(to)"
    }

    static func avg(_ value: Double) -> String {
        avgFormatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    static func daysWord(_ days: Int) -> String {
        days == 1 ? "dzień" : "dni"
    }

    static func previousPeriodPhrase(_ days: Int) -> String {
        days == 1 ? "poprzedniego dnia" : "poprzednich \(days) dni"
    }

    static func previousPeriodIn(_ days: Int) -> String {
        days == 1 ? "poprzednim dniu" : "poprzednich \(days) dniach"
    }

    static func monthsPhrase(_ months: Int) -> String {
        if months == 6 { return "pół roku" }
        if months == 12 { return "rok" }
        if (2...4).contains(months % 10) && !(12...14).contains(months % 100) { return "\(months) miesiące" }
        return "\(months) miesięcy"
    }
}
