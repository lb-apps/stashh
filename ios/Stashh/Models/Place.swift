//
//  Place.swift
//  Stashh
//

import Foundation

/// A place saved to the person's library. Maps to the `SavedPlace` backend DTO.
struct Place: Codable, Identifiable, Sendable, Hashable {
    let id: String
    let googlePlaceId: String?
    let name: String
    let address: String?
    let shortFormattedAddress: String?
    let city: String?
    let district: String?
    let country: String?
    let location: Coordinate?
    /// Google's own primary type ("coffee_shop"); `categoryGroup` is what the app shows.
    let category: String?
    let categoryGroup: PlaceCategory
    let rating: Double?
    let ratingCount: Int?
    let priceLevel: Int?
    let thumbnailUrl: String?
    let websiteUrl: String?
    let phoneNumber: String?
    let googleMapsUri: String?
    let businessStatus: String?
    let instagramUsername: String?
    /// Weekly opening periods in the venue's local time; `nil` when Google has none.
    let openingHours: [OpeningPeriod]?
    let utcOffsetMinutes: Int?
    let recommendations: [VenueRecommendation]
    var notes: String?
    let savedAt: Date
    var visitedAt: Date?
    var listIds: [String]
    let source: PlaceSource?
    /// Distance in metres from the queried coordinate; only in nearby responses.
    let distanceM: Double?
}

extension Place {
    /// The neighbourhood, or the city when there is none.
    var area: String? { district ?? city }

    var closure: Closure? { businessStatus.flatMap(Closure.init) }

    /// Google's word that a venue has closed, for now or for good.
    enum Closure: String, Sendable {
        case temporarily = "closed_temporarily"
        case permanently = "closed_permanently"
    }
}
