//
//  DistanceFilter.swift
//  Stashh
//

import SwiftUI

/// How far from the person, on a slider that stops at round distances and ends at "any".
struct DistanceFilter: View {
    @Binding var filters: PlaceFilters

    @Environment(LocationStore.self) private var location
    @Environment(\.locale) private var locale

    private var value: String {
        filters.distance.map { PlaceMeta.format(meters: $0, locale: locale) } ?? String(localized: .filterAnyDistance)
    }

    var body: some View {
        FilterSection(title: .filterDistance, value: location.coordinate == nil ? nil : value) {
            if location.coordinate == nil {
                Text(.filterLocationOff).textStyle(.caption).foregroundStyle(AppColor.textSecondary)
            } else {
                Slider(value: $filters.distanceStop, in: 0...Double(PlaceFilters.distances.count), step: 1) { Text(.filterDistance) }
                    .accessibilityValue(Text(value))
            }
        }
    }
}
