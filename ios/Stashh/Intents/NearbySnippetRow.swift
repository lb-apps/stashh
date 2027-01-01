//
//  NearbySnippetRow.swift
//  Stashh
//

import UIKit

/// A place as the snippet draws it. A snippet loads nothing once it is up, so the photo comes with it.
struct NearbySnippetRow: Identifiable, Sendable {
    let place: Place
    let distance: String?
    let photo: UIImage?

    var id: String { place.id }

    private static let photoPixels = 200

    static func loaded(_ places: [Place], here: Coordinate) async -> [NearbySnippetRow] {
        await withTaskGroup { group in
            for (position, place) in places.enumerated() {
                group.addTask {
                    let url = place.thumbnailUrl.flatMap(URL.init(string:))
                    let photo = if let url { try? await ImagePipeline.shared.image(for: url, maxPixels: photoPixels) } else { UIImage?.none }
                    let distance = PlaceMeta.distance(from: here, to: place.location, locale: .current)
                    return (position, NearbySnippetRow(place: place, distance: distance, photo: photo))
                }
            }
            return await group.reduce(into: []) { $0.append($1) }.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }
}
