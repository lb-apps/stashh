//
//  HoursSection.swift
//  Stashh
//

import SwiftUI

/// Today's hours; the week under them.
struct HoursSection: View {
    let place: Place
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @State private var isExpanded = false

    var body: some View {
        if place.closure != .permanently, let hours = OpeningHours(place) {
            let today = hours.today(at: .now)
            GroupBox {
                DisclosureGroup(isExpanded: $isExpanded.animation(Motion.soft)) {
                    VStack(spacing: Spacing.sm) {
                        ForEach(OpeningHours.weekdays(startingOn: calendar.firstWeekday), id: \.self) { day in
                            HoursRow(
                                day: TimePoint.weekdayName(day, locale: locale),
                                hours: text(hours.hours(on: day)),
                                isToday: day == today
                            )
                        }
                    }
                    .padding(.top, Spacing.lg)
                } label: {
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(.placeHours).textStyle(.headline).foregroundStyle(AppColor.textPrimary)
                        if !isExpanded {
                            HStack(spacing: Spacing.xs) {
                                Text(.placeToday)
                                Text(text(hours.hours(on: today)))
                            }
                            .textStyle(.body)
                            .foregroundStyle(AppColor.textSecondary)
                            .transition(.opacity)
                        }
                    }
                }
                .tint(AppColor.textSecondary)
            }
            .padding(.horizontal, Spacing.gutter)
        }
    }

    private func text(_ day: OpeningHours.Day) -> String {
        switch day {
        case .closed: String(localized: .placeClosed)
        case .allDay: String(localized: .placeOpenAllDayLong)
        case .ranges(let ranges):
            ranges.map { "\($0.open.formatted(locale: locale)) – \($0.close.formatted(locale: locale))" }.joined(separator: "\n")
        }
    }
}
