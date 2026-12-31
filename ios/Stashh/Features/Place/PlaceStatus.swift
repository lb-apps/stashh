//
//  PlaceStatus.swift
//  Stashh
//

import SwiftUI

/// The hanging sign: open until when, closed until when, or Google's word that it has shut.
struct PlaceStatus: View {
    let place: Place

    @Environment(\.locale) private var locale

    var body: some View {
        Group {
            if let closure = place.closure {
                OpenSign(isOpen: false, title: closure == .permanently ? .placeClosedPermanently : .placeClosedTemporarily)
            } else if let hours = OpeningHours(place) {
                TimelineView(.everyMinute) { context in
                    switch hours.nextChange(at: context.date) {
                    case .open(let until):
                        OpenSign(isOpen: true, title: .placeOpen, detail: openDetail(until: until))
                    case .closed(let opens, let sameDay):
                        OpenSign(isOpen: false, title: .placeClosed, detail: closedDetail(opens: opens, sameDay: sameDay))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func openDetail(until: TimePoint?) -> String {
        guard let until else { return String(localized: .placeOpenAllDay) }
        return String(localized: .placeOpenUntil(until.formatted(locale: locale)))
    }

    private func closedDetail(opens: TimePoint, sameDay: Bool) -> String {
        let time = opens.formatted(locale: locale)
        if sameDay { return String(localized: .placeOpensAt(time)) }
        return String(localized: .placeOpensOn(TimePoint.weekdayName(opens.day, locale: locale), time))
    }
}
