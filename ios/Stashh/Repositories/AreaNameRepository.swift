//
//  AreaNameRepository.swift
//  Stashh
//

import MapKit

protocol AreaNameRepositoryProtocol: Sendable {
    /// What people call the part of the world around a point, or nothing when it has no name.
    func name(at coordinate: Coordinate) async -> String?
}

/// Apple Maps' own names, in the person's language: a district in İstanbul, a city elsewhere.
struct AppleAreaNameRepository: AreaNameRepositoryProtocol {

    func name(at coordinate: Coordinate) async -> String? {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        guard let item = try? await MKReverseGeocodingRequest(location: location)?.mapItems.first else { return nil }
        let address = item.addressRepresentations
        // On water the country stands in for the city, and the water itself is the item's name.
        if let city = address?.cityName, !city.isEmpty, city != address?.regionName { return city }
        return item.name
    }
}
