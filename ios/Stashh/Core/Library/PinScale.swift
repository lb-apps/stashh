//
//  PinScale.swift
//  Stashh
//

import Foundation

/// How big a pin is drawn: four fifths up close, down to two fifths over a whole region.
enum PinScale {

    private static let stops: [(zoom: Double, scale: Double)] = [(9, 0.4), (12, 0.65), (15, 0.8)]

    /// - Parameter longitudeSpan: Degrees of longitude across the map.
    static func at(longitudeSpan: Double) -> Double {
        // Web Mercator zoom for a phone-wide map, the web's own curve.
        let zoom = log2(360 / max(longitudeSpan, 0.000_1))
        guard zoom > stops[0].zoom else { return stops[0].scale }
        for (low, high) in zip(stops, stops.dropFirst()) where zoom <= high.zoom {
            return low.scale + (zoom - low.zoom) / (high.zoom - low.zoom) * (high.scale - low.scale)
        }
        return stops[stops.count - 1].scale
    }
}
