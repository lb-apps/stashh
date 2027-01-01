//
//  RecentPlacesView.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

struct RecentPlacesView: View {
    let content: PlacesEntry.Content

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch content {
        case .places(let places):
            if family == .systemMedium {
                PlaceRowOfTiles(places: places)
            } else if let place = places.first {
                NewestPlace(place: place).widgetURL(place.url)
            }
        case .empty, .needsLocation, .nothingNearby:
            WidgetNotice(symbol: "square.and.arrow.up", text: .widgetEmpty)
        }
    }
}
