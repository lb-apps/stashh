//
//  OpeningHoursTests.swift
//  StashhTests
//

import Foundation
import Testing
@testable import Stashh

@Suite("Opening hours")
struct OpeningHoursTests {

    private func hours(_ periods: OpeningPeriod...) throws -> OpeningHours {
        try #require(OpeningHours(periods: periods, utcOffsetMinutes: 180))
    }

    @Test("Without periods there are no hours")
    func unknown() {
        #expect(OpeningHours(periods: nil, utcOffsetMinutes: 180) == nil)
        #expect(OpeningHours(periods: [], utcOffsetMinutes: 180) == nil)
    }

    @Test("Open from the opening minute to the one before closing", arguments: [
        ("08:59", false), ("09:00", true), ("17:59", true), ("18:00", false),
    ])
    func edges(time: String, isOpen: Bool) throws {
        let hours = try hours(.from(1, "09:00", to: 1, "18:00"))
        #expect(hours.isOpen(at: Moment.istanbul(1, time)) == isOpen)
    }

    @Test("A night that ends after midnight is still open in the small hours")
    func pastMidnight() throws {
        let hours = try hours(.from(5, "17:00", to: 6, "02:00"))
        #expect(hours.isOpen(at: Moment.istanbul(6, "01:30")))
        #expect(!hours.isOpen(at: Moment.istanbul(6, "02:00")))
        #expect(hours.nextChange(at: Moment.istanbul(5, "23:00")) == .open(until: .at(6, "02:00")))
    }

    @Test("Saturday night runs into Sunday, across the end of the week")
    func acrossTheWeek() throws {
        let hours = try hours(.from(6, "20:00", to: 0, "03:00"))
        #expect(hours.isOpen(at: Moment.istanbul(6, "23:00")))
        #expect(hours.isOpen(at: Moment.istanbul(0, "02:59")))
        #expect(!hours.isOpen(at: Moment.istanbul(0, "03:00")))
    }

    @Test("Read on the venue's clock, not the phone's")
    func venueClock() throws {
        let period = OpeningPeriod.from(1, "09:00", to: 1, "18:00")
        let noonInIstanbul = Moment.istanbul(1, "12:00")
        #expect(try #require(OpeningHours(periods: [period], utcOffsetMinutes: 180)).isOpen(at: noonInIstanbul))
        // The same moment is 04:00 in New York.
        #expect(try !#require(OpeningHours(periods: [period], utcOffsetMinutes: -300)).isOpen(at: noonInIstanbul))
    }

    @Test("No closing time means open around the clock")
    func alwaysOpen() throws {
        let hours = try hours(OpeningPeriod(open: .at(0, "00:00"), close: nil))
        #expect(hours.isOpen(at: Moment.istanbul(3, "04:00")))
        #expect(hours.nextChange(at: Moment.istanbul(3, "04:00")) == .open(until: nil))
        #expect(hours.hours(on: 4) == .allDay)
    }

    @Test("Days that join at midnight are one opening")
    func joined() throws {
        let hours = try hours(.from(1, "10:00", to: 2, "00:00"), .from(2, "00:00", to: 2, "04:00"))
        #expect(hours.nextChange(at: Moment.istanbul(1, "22:00")) == .open(until: .at(2, "04:00")))
    }

    @Test("Seven whole days never close")
    func sevenDays() throws {
        let periods = (0..<7).map { OpeningPeriod.from($0, "00:00", to: ($0 + 1) % 7, "00:00") }
        let hours = try #require(OpeningHours(periods: periods, utcOffsetMinutes: 180))
        #expect(hours.nextChange(at: Moment.istanbul(3, "15:00")) == .open(until: nil))
        #expect(hours.hours(on: 3) == .allDay)
    }

    @Test("Closed: says when it opens, and whether that is today")
    func opensNext() throws {
        let hours = try hours(.from(1, "17:00", to: 1, "23:00"), .from(3, "17:00", to: 3, "23:00"))
        #expect(hours.nextChange(at: Moment.istanbul(1, "14:00")) == .closed(opens: .at(1, "17:00"), sameDay: true))
        #expect(hours.nextChange(at: Moment.istanbul(1, "23:30")) == .closed(opens: .at(3, "17:00"), sameDay: false))
        #expect(hours.nextChange(at: Moment.istanbul(6, "12:00")) == .closed(opens: .at(1, "17:00"), sameDay: false))
    }

    @Test("Only open once a week, and it has just shut: not \"today\"")
    func sameWeekdayNextWeek() throws {
        let hours = try hours(.from(2, "09:00", to: 2, "12:00"))
        #expect(hours.nextChange(at: Moment.istanbul(2, "13:00")) == .closed(opens: .at(2, "09:00"), sameDay: false))
    }

    @Test("A day with a break has both ranges in order")
    func split() throws {
        let hours = try hours(.from(1, "18:00", to: 1, "22:00"), .from(1, "09:00", to: 1, "14:00"))
        #expect(hours.hours(on: 1) == .ranges([
            .init(open: .at(1, "09:00"), close: .at(1, "14:00")),
            .init(open: .at(1, "18:00"), close: .at(1, "22:00")),
        ]))
        #expect(hours.hours(on: 2) == .closed)
    }

    @Test("Closed for good is closed, whatever the hours say")
    func closedForGood() {
        let hours = [OpeningPeriod.from(1, "09:00", to: 1, "18:00")]
        let noon = Moment.istanbul(1, "12:00")
        #expect(Place.fixture(hours: hours).isOpen(at: noon) == true)
        #expect(Place.fixture(hours: hours, businessStatus: "closed_permanently").isOpen(at: noon) == false)
        #expect(Place.fixture().isOpen(at: noon) == nil)
    }

    @Test("Weeks start where the calendar says, and names match Google's days")
    func weekdays() {
        #expect(OpeningHours.weekdays(startingOn: 1) == [0, 1, 2, 3, 4, 5, 6])
        #expect(OpeningHours.weekdays(startingOn: 2) == [1, 2, 3, 4, 5, 6, 0])
        #expect(TimePoint.weekdayName(0, locale: Locale(identifier: "en_US")) == "Sunday")
        #expect(TimePoint.weekdayName(2, locale: Locale(identifier: "tr_TR")) == "Salı")
        #expect(TimePoint.at(2, "08:05").formatted(locale: Locale(identifier: "tr_TR")) == "8:05")
    }
}
