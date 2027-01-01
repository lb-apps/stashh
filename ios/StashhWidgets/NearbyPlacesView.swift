//
//  NearbyPlacesView.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

struct NearbyPlacesView: View {
    let content: PlacesEntry.Content

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch content {
        case .places(let places):
            if family == .systemMedium {
                PlaceRowOfTiles(places: places)
            } else if let place = places.first {
                NearestPlace(place: place).widgetURL(place.url)
            }
        case .empty:
            WidgetNotice(symbol: "square.and.arrow.up", text: .widgetEmpty)
        case .needsLocation:
            WidgetNotice(symbol: "location.fill", text: .widgetLocationOff)
        case .nothingNearby:
            WidgetNotice(symbol: "figure.walk", text: .nearbyNone)
        }
    }
}
