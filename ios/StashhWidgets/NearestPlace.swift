//
//  NearestPlace.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

/// On the lock screen, in the system's own type and single colour.
struct NearestPlace: View {
    let place: WidgetPlace

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(place.name).font(.headline).lineLimit(2).widgetAccentable()
            if let distance = place.detail {
                Label(distance, systemImage: "location.fill")
                    .font(.body)
                    .labelIconToTitleSpacing(Spacing.xxs)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
