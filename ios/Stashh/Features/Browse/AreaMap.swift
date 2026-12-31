//
//  AreaMap.swift
//  Stashh
//

import MapKit
import SwiftUI

/// The area's pins on a still map: it scrolls with the page, and a pin opens its place.
struct AreaMap: View {
    let places: [Place]
    @Environment(Router.self) private var router

    /// The status bar and the glass buttons over the map: pins are framed below them.
    private static let barHeight: CGFloat = 96

    var body: some View {
        let located = places.filter { $0.location != nil }
        if let region = MKCoordinateRegion(around: places.compactMap(\.location)) {
            Map(initialPosition: .region(region), interactionModes: []) {
                ForEach(located) { place in
                    if let location = place.location {
                        Annotation(place.name, coordinate: location.clLocation, anchor: .center) {
                            Button { router.open(place, entry: .area) } label: {
                                MapPinView(
                                    category: place.categoryGroup,
                                    name: place.name,
                                    isSelected: router.openPlaceId == place.id,
                                    scale: 0.75
                                )
                                .animation(Motion.pop, value: router.openPlaceId)
                            }
                            .buttonStyle(.pressableTight)
                            .accessibilityLabel(Text(place.name))
                        }
                        .annotationTitles(.hidden)
                    }
                }
            }
            .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
            .safeAreaPadding(.top, Self.barHeight)
        }
    }
}
