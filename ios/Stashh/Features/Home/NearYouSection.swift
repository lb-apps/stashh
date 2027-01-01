//
//  NearYouSection.swift
//  Stashh
//

import SwiftUI

/// The places within a walk as cards; none, and there is no section. Without a position, the button that
/// asks for it.
struct NearYouSection: View {
    private static let limit = 8

    @Environment(\.analytics) private var analytics
    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(Router.self) private var router

    var body: some View {
        if let origin = location.coordinate {
            let nearby = library.places.nearby(origin)
            if !nearby.isEmpty {
                PageSection(title: .homeNearYou, onMore: { openMap(of: nearby) }, isEdgeToEdge: true) {
                    PlaceRail(places: Array(nearby.prefix(Self.limit)), entry: .home)
                }
            }
        } else {
            PageSection(title: .homeNearYou, isAmongLinks: true) { LocationPrompt() }
        }
    }

    private func openMap(of nearby: [Place]) {
        analytics.track(.nearbyMapOpened(placeCount: nearby.count, hasLocation: true))
        router.push(.nearby)
    }
}
