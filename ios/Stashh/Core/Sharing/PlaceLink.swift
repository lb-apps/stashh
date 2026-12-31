//
//  PlaceLink.swift
//  Stashh
//

import Foundation

/// Opens a saved place from a widget. The system hands a widget's link to its own app, so the scheme
/// is not registered: no other app or page can use it.
struct PlaceLink: Equatable, Sendable {
    let placeId: String

    private static let scheme = "stashh"
    private static let host = "place"

    init(placeId: String) {
        self.placeId = placeId
    }

    init?(url: URL) {
        guard url.scheme == Self.scheme, url.host() == Self.host, url.pathComponents.count == 2 else { return nil }
        placeId = url.lastPathComponent
    }

    var url: URL? {
        var parts = URLComponents()
        parts.scheme = Self.scheme
        parts.host = Self.host
        parts.path = "/\(placeId)"
        return parts.url
    }
}
