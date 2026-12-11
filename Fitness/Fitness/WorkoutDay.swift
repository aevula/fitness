import Foundation

enum WorkoutDay {
    private static let storageTimeZone = TimeZone(secondsFromGMT: 0)!

    private static var storageCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = storageTimeZone
        return calendar
    }

    static func from(_ date: Date, timeZone: TimeZone = .current) -> Date {
        var localCalendar = Calendar(identifier: .gregorian)
        localCalendar.timeZone = timeZone
        let day = localCalendar.dateComponents([.year, .month, .day], from: date)
        return storageCalendar.date(from: day)!
    }

    static func label(_ date: Date, locale: Locale = .current) -> String {
        var style = Date.FormatStyle(date: .abbreviated, time: .omitted)
        style.calendar = storageCalendar
        style.timeZone = storageTimeZone
        style.locale = locale
        return date.formatted(style)
    }
}
