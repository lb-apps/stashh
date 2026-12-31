//
//  DirectionsButton.swift
//  Stashh
//

import MapKit
import SwiftUI

/// Straight into Apple Maps' directions; a place without a location is looked up by its address.
struct DirectionsButton: View {
    let place: Place

    @Environment(\.analytics) private var analytics
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button(action: openDirections) {
            Label(.placeDirections, systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                .textStyle(.label)
                .lineLimit(1)
        }
        .buttonStyle(.glassProminent)
    }

    private func openDirections() {
        analytics.track(.directionsOpened)
        if let location = place.location {
            let item = MKMapItem(
                location: CLLocation(latitude: location.latitude, longitude: location.longitude), address: nil
            )
            item.name = place.name
            item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault])
        } else {
            let query = [place.name, place.address].compactMap(\.self).joined(separator: ", ")
            var link = URLComponents(string: "https://maps.apple.com/")
            link?.queryItems = [URLQueryItem(name: "q", value: query)]
            if let url = link?.url { openURL(url) }
        }
    }
}
