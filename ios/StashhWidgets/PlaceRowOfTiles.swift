//
//  PlaceRowOfTiles.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

/// Three places side by side; each opens its own.
struct PlaceRowOfTiles: View {
    let places: [WidgetPlace]

    @Environment(\.widgetContentMargins) private var margins

    var body: some View {
        HStack(spacing: Spacing.lg) {
            ForEach(places) { place in
                if let url = place.url {
                    Link(destination: url) { WidgetTile(place: place) }
                }
            }
            // One or two places keep the size they have among three.
            ForEach(places.count..<max(places.count, WidgetFamily.systemMedium.placeCount), id: \.self) { _ in
                Color.clear
            }
        }
        .padding(margins)
    }
}
