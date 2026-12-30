//
//  Place.swift
//  Stashh
//

import Foundation

// MARK: - Place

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

// MARK: - PlaceSource

/// The post a place was found in.
struct PlaceSource: Codable, Sendable, Hashable {
    let url: String?
    let type: SourceType?
    let thumbnailUrl: String?
    let authorUsername: String?
}

enum SourceType: String, Codable, Sendable {
    case reel, post, story, tiktok
}

// MARK: - OpeningPeriod

/// One Google opening period. A `nil` `close` means open around the clock.
struct OpeningPeriod: Codable, Sendable, Hashable {
    let open: TimePoint
    let close: TimePoint?
}

/// A weekday and wall-clock time. `day` is 0 = Sunday … 6 = Saturday, as Google counts.
struct TimePoint: Codable, Sendable, Hashable {
    let day: Int
    let hour: Int
    let minute: Int
}

// MARK: - Coordinate

struct Coordinate: Codable, Sendable, Hashable {
    let latitude: Double
    let longitude: Double
}

// MARK: - VenueRecommendation

/// A tip the video gave about the place.
struct VenueRecommendation: Codable, Sendable, Hashable {
    let summary: String
    let kind: RecommendationKind
}

enum RecommendationKind: String, Codable, Sendable, CaseIterable {
    case dish, drink, cocktail, dessert, activity, ordering, timing, general

    /// A kind this version does not know yet is a plain tip.
    init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = RecommendationKind(rawValue: raw) ?? .general
    }
}

// MARK: - Responses

/// GET /places: `{ items, total_count }`
struct SavedPlaceListData: Decodable, Sendable {
    let items: [Place]
    let totalCount: Int
}

/// POST /places: `{ results: [...] }`
struct AddPlacesResult: Decodable, Sendable {
    let results: [AddPlaceResultEntry]
}

struct AddPlaceResultEntry: Codable, Sendable {
    /// The saved place's id, used for everything after this.
    let placeId: String
    let googlePlaceId: String
    /// `false` when the place was already in the library.
    let created: Bool
}

/// GET /places/photos/:id: a page of photo URLs and how many the place has.
struct PlacePhotosData: Codable, Sendable {
    let urls: [String]
    let total: Int
}
