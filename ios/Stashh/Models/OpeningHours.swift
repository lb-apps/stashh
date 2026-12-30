//
//  OpeningHours.swift
//  Stashh
//

import Foundation

// MARK: - OpeningHours

/// A venue's week from Google's periods, read in the venue's own local time.
///
/// Weekdays are Google's: 0 = Sunday … 6 = Saturday. A period with no close is open around the
/// clock, and a period may close on a later day than it opens, past Saturday night included.
struct OpeningHours: Sendable, Hashable {

    static let minutesPerDay = 24 * 60
    static let minutesPerWeek = 7 * minutesPerDay

    private let periods: [OpeningPeriod]
    private let utcOffsetMinutes: Int?

    /// `nil` when Google has no hours for the place.
    init?(periods: [OpeningPeriod]?, utcOffsetMinutes: Int?) {
        guard let periods, !periods.isEmpty else { return nil }
        self.periods = periods
        self.utcOffsetMinutes = utcOffsetMinutes
    }

    init?(_ place: Place) {
        self.init(periods: place.openingHours, utcOffsetMinutes: place.utcOffsetMinutes)
    }

    // MARK: Now

    func isOpen(at date: Date) -> Bool {
        let now = weekMinute(at: date)
        return periods.contains { $0.covers(now) }
    }

    /// The next change of state.
    enum Change: Sendable, Hashable {
        /// Open, until `nil` when it never closes.
        case open(until: TimePoint?)
        /// Closed, and whether it opens again later today.
        case closed(opens: TimePoint, sameDay: Bool)
    }

    func nextChange(at date: Date) -> Change {
        if isAlwaysOpen { return .open(until: nil) }
        let now = weekMinute(at: date)

        if let current = periods.first(where: { $0.covers(now) }), var until = current.close {
            // Back-to-back periods (closes at midnight, reopens at midnight) are one opening.
            for _ in periods {
                guard
                    let next = periods.first(where: { $0.open.weekMinute == until.weekMinute % Self.minutesPerWeek }),
                    let close = next.close
                else { break }
                if next == current { return .open(until: nil) }
                until = close
            }
            return .open(until: until)
        }

        func delta(_ period: OpeningPeriod) -> Int {
            (period.open.weekMinute - now + Self.minutesPerWeek) % Self.minutesPerWeek
        }
        let upcoming = periods.min { delta($0) < delta($1) } ?? periods[0]
        let sameDay = upcoming.open.day == now / Self.minutesPerDay && delta(upcoming) < Self.minutesPerDay
        return .closed(opens: upcoming.open, sameDay: sameDay)
    }

    // MARK: Week

    enum Day: Sendable, Hashable {
        case closed
        case allDay
        case ranges([Range])
    }

    struct Range: Sendable, Hashable {
        let open: TimePoint
        let close: TimePoint
    }

    /// 0 = Sunday, in the venue's local time.
    func today(at date: Date) -> Int {
        weekMinute(at: date) / Self.minutesPerDay
    }

    func hours(on day: Int) -> Day {
        if isAlwaysOpen { return .allDay }
        let ranges = periods
            .filter { $0.open.day == day }
            .sorted { $0.open.weekMinute < $1.open.weekMinute }
            .compactMap { period in period.close.map { Range(open: period.open, close: $0) } }
        guard let first = ranges.first else { return .closed }
        // Midnight to midnight is a whole day.
        let span = (first.close.weekMinute - first.open.weekMinute + Self.minutesPerWeek) % Self.minutesPerWeek
        if ranges.count == 1, first.open.hour == 0, first.open.minute == 0, span == Self.minutesPerDay { return .allDay }
        return .ranges(ranges)
    }

    /// The seven days in the order the calendar's week starts.
    static func weekdays(startingOn firstWeekday: Int) -> [Int] {
        (0..<7).map { (firstWeekday - 1 + $0) % 7 }
    }

    // MARK: Private

    private var isAlwaysOpen: Bool { periods.contains { $0.close == nil } }

    /// Minutes since Sunday 00:00 at the venue. Places saved before the backend stored the offset
    /// fall back to the device's, which is nearly always the same city.
    private func weekMinute(at date: Date) -> Int {
        let offset = utcOffsetMinutes.map { $0 * 60 } ?? TimeZone.current.secondsFromGMT(for: date)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: offset) ?? .gmt
        let parts = calendar.dateComponents([.weekday, .hour, .minute], from: date)
        return ((parts.weekday ?? 1) - 1) * Self.minutesPerDay + (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}

// MARK: - Week minutes

extension TimePoint {
    /// Minutes since Sunday 00:00.
    var weekMinute: Int { day * OpeningHours.minutesPerDay + hour * 60 + minute }

    /// "08:00" / "8:00 AM", in the reader's locale.
    func formatted(locale: Locale) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale)
        style.timeZone = .gmt
        return Self.sunday.addingTimeInterval(TimeInterval((hour * 60 + minute) * 60)).formatted(style)
    }

    /// "Tuesday" / "Salı"
    static func weekdayName(_ day: Int, width: Date.FormatStyle.Symbol.Weekday = .wide, locale: Locale) -> String {
        var style = Date.FormatStyle(locale: locale).weekday(width)
        style.timeZone = .gmt
        return sunday.addingTimeInterval(TimeInterval(day * 86_400)).formatted(style)
    }

    /// 7 January 2024, a Sunday, 00:00 UTC: adding a Google day lands on that weekday.
    private static let sunday = Date(timeIntervalSince1970: 1_704_585_600)
}

private extension OpeningPeriod {
    func covers(_ minute: Int) -> Bool {
        guard let close else { return true }
        let start = open.weekMinute
        var end = close.weekMinute
        if end <= start { end += OpeningHours.minutesPerWeek }
        return (minute >= start && minute < end)
            || (minute + OpeningHours.minutesPerWeek >= start && minute + OpeningHours.minutesPerWeek < end)
    }
}

// MARK: - Place

extension Place {
    /// Open right now? Never while Google reports it closed; `nil` when the hours are unknown.
    func isOpen(at date: Date = .now) -> Bool? {
        if closure != nil { return false }
        return OpeningHours(self)?.isOpen(at: date)
    }
}
