//
//  LibraryMap.swift
//  Stashh
//

import MapKit
import SwiftUI

/// The person's places on Apple's map. This is UIKit's `MKMapView` because SwiftUI's `Map` has no
/// clustering: here MapKit itself merges pins that run into each other and parts them again, while
/// the fingers are still zooming.
struct LibraryMap: UIViewRepresentable {
    let places: [Place]
    /// Drawn larger, with its name, and never merged.
    let selectedId: String?
    /// The person, with the walking circles around them.
    let here: Coordinate?
    let move: MapMove?
    /// How much of the map's bottom is under other things. What it shows stays clear of them.
    let coveredBottom: CGFloat
    /// Tips from the videos may come up over the places while the map is still.
    let showsTips: Bool
    /// A tip in the person's language.
    let words: (VenueRecommendation) -> String
    let open: (Place) -> Void
    let tappedGround: () -> Void
    /// The map came to rest: its middle, and how many metres it shows from side to side.
    let rested: (Coordinate, Double) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeCoordinator() -> LibraryMapCoordinator { LibraryMapCoordinator() }

    func makeUIView(context: Context) -> LibraryMapView {
        let map = LibraryMapView()
        context.coordinator.attach(to: map)
        return map
    }

    func updateUIView(_ map: LibraryMapView, context: Context) {
        context.coordinator.reduceMotion = reduceMotion
        context.coordinator.update(to: self)
    }

    static func dismantleUIView(_ map: LibraryMapView, coordinator: LibraryMapCoordinator) {
        coordinator.stop()
    }
}
