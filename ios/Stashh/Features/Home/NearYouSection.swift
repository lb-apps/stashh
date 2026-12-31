//
//  NearYouSection.swift
//  Stashh
//

import SwiftUI

/// The nearest places as cards, or the button that asks where the person is: nearest first would
/// otherwise only repeat the newest saves.
struct NearYouSection: View {
    private static let limit = 8

    @Environment(\.analytics) private var analytics
    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(Router.self) private var router

    var body: some View {
        if let origin = location.coordinate {
            let nearest = Array(library.places.nearestFirst(to: origin).prefix(Self.limit))
            PageSection(title: .homeNearYou, onMore: { showOnMap(nearest) }, isEdgeToEdge: true) {
                PlaceRail(places: nearest, entry: .home)
            }
        } else {
            PageSection(title: .homeNearYou) { LocationPrompt() }
        }
    }

    private func showOnMap(_ nearest: [Place]) {
        analytics.track(.nearbyMapOpened(placeCount: library.places.count { $0.location != nil }, hasLocation: location.coordinate != nil))
        router.showOnMap(MapRequest(frame: .nearby, cards: nearest.map(\.id)))
    }
}
