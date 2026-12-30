//
//  PinLayout.swift
//  Stashh
//

import Foundation

/// A pin on the map: one place, or several too close to tell apart at this zoom.
struct MapPin: Identifiable, Hashable, Sendable {
    /// The first place's id, so a pin that gains or loses neighbours keeps its identity.
    let id: String
    let coordinate: Coordinate
    let places: [Place]

    var isCluster: Bool { places.count > 1 }
}

/// Which pins to draw for what the map shows. SwiftUI's map neither groups nor culls, and every
/// annotation is a live view, so only what is on screen is handed to it.
enum PinLayout {

    /// Pins closer than this, in points, become one.
    private static let mergeDistance = 34.0
    /// How far past the edge pins are kept, as a share of the screen, so a pan does not show gaps.
    private static let overscan = 0.35

    /// - Parameters:
    ///   - span: Degrees of latitude and longitude across the map.
    ///   - width: The map's width in points.
    ///   - selected: Drawn on its own whatever is beside it.
    static func pins(
        for places: [Place],
        center: Coordinate,
        span: (latitude: Double, longitude: Double),
        width: Double,
        selected: String?
    ) -> [MapPin] {
        guard width > 0, span.longitude > 0 else { return [] }
        let pointsPerDegree = width / span.longitude
        // A degree of latitude is longer than one of longitude away from the equator.
        let stretch = 1 / max(0.05, cos(center.latitude * .pi / 180))
        let latitudeReach = span.latitude * (0.5 + overscan)
        let longitudeReach = span.longitude * (0.5 + overscan)

        var pins: [(x: Double, y: Double, places: [Place])] = []
        for place in places {
            guard let location = place.location else { continue }
            // Shortest way round, so the date line is not an edge.
            let dLongitude = (location.longitude - center.longitude).remainder(dividingBy: 360)
            let dLatitude = location.latitude - center.latitude
            guard abs(dLongitude) <= longitudeReach, abs(dLatitude) <= latitudeReach else { continue }
            let x = dLongitude * pointsPerDegree
            let y = dLatitude * stretch * pointsPerDegree

            let near = place.id == selected ? nil : pins.firstIndex { pin in
                pin.places[0].id != selected && hypot(pin.x - x, pin.y - y) < mergeDistance
            }
            if let near {
                pins[near].places.append(place)
            } else {
                pins.append((x, y, [place]))
            }
        }
        // Last is drawn on top: the selected pin and its name go over their neighbours.
        let ordered = pins.filter { $0.places[0].id != selected } + pins.filter { $0.places[0].id == selected }
        return ordered.compactMap { pin in
            guard let first = pin.places.first, let location = first.location else { return nil }
            return MapPin(id: first.id, coordinate: location, places: pin.places)
        }
    }

    /// How big a pin is drawn: four fifths up close, down to two fifths over a whole region.
    static func scale(longitudeSpan: Double) -> Double {
        // Web Mercator zoom for a phone-wide map, the web's own curve.
        let zoom = log2(360 / max(longitudeSpan, 0.000_1))
        let stops: [(zoom: Double, scale: Double)] = [(9, 0.4), (12, 0.65), (15, 0.8)]
        guard zoom > stops[0].zoom else { return stops[0].scale }
        for (low, high) in zip(stops, stops.dropFirst()) where zoom <= high.zoom {
            return low.scale + (zoom - low.zoom) / (high.zoom - low.zoom) * (high.scale - low.scale)
        }
        return stops[stops.count - 1].scale
    }
}
