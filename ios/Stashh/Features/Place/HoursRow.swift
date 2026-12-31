//
//  HoursRow.swift
//  Stashh
//

import SwiftUI

/// A day of the week and its hours.
struct HoursRow: View {
    let day: String
    let hours: String
    let isToday: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(day)
            Spacer()
            Text(hours).multilineTextAlignment(.trailing).monospacedDigit()
        }
        .textStyle(.body.weight(isToday ? .bold : .regular))
        .foregroundStyle(isToday ? AppColor.textPrimary : AppColor.textSecondary)
        .accessibilityElement(children: .combine)
    }
}
