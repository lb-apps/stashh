//
//  Fixtures.swift
//  StashhTests
//

import Foundation
@testable import Stashh

extension Place {
    static func fixture(
        id: String = UUID().uuidString,
        googlePlaceId: String? = nil,
        name: String = "Place",
        district: String? = nil,
        city: String? = nil,
        country: String? = nil,
        location: Coordinate? = nil,
        category: PlaceCategory = .food,
        rating: Double? = nil,
        priceLevel: Int? = nil,
        hours: [OpeningPeriod]? = nil,
        utcOffsetMinutes: Int? = 180,
        businessStatus: String? = nil,
        notes: String? = nil,
        savedAt: Date = Date(timeIntervalSince1970: 0),
        visitedAt: Date? = nil,
        listIds: [String] = [],
        thumbnailUrl: String? = nil,
        tips: [VenueRecommendation] = []
    ) -> Place {
        Place(
            id: id, googlePlaceId: googlePlaceId, name: name, address: nil, shortFormattedAddress: nil, city: city,
            district: district, country: country, location: location, category: nil, categoryGroup: category,
            rating: rating, ratingCount: nil, priceLevel: priceLevel, thumbnailUrl: thumbnailUrl, websiteUrl: nil,
            phoneNumber: nil, googleMapsUri: nil, businessStatus: businessStatus, instagramUsername: nil,
            openingHours: hours, utcOffsetMinutes: utcOffsetMinutes, recommendations: tips, notes: notes,
            savedAt: savedAt, visitedAt: visitedAt, listIds: listIds, source: nil, distanceM: nil
        )
    }
}

extension PlaceList {
    static func fixture(id: String, title: String = "List", placeCount: Int = 0) -> PlaceList {
        PlaceList(
            id: id, title: title, description: nil, emoji: nil, coverCategory: nil, placeCount: placeCount,
            createdAt: .distantPast, updatedAt: .distantPast
        )
    }
}

extension RecognitionSummary {
    static func fixture(
        id: String,
        status: RecognitionStatus = .completed,
        resultId: String? = nil,
        placeCount: Int = 0,
        places: [RecognitionPlace]? = nil,
        errorCode: RecognitionErrorCode? = nil
    ) -> RecognitionSummary {
        RecognitionSummary(
            recognitionId: id, status: status, stage: nil, sourceUrl: nil, sourceType: nil, sourceThumbnailUrl: nil,
            authorUsername: nil, resultId: resultId, placeCount: placeCount, places: places, errorCode: errorCode,
            createdAt: .distantPast, finishedAt: nil
        )
    }
}

extension OpeningPeriod {
    /// Days are Google's: 0 = Sunday. Times are "HH:mm".
    static func from(_ day: Int, _ open: String, to closeDay: Int, _ close: String) -> OpeningPeriod {
        OpeningPeriod(open: .at(day, open), close: .at(closeDay, close))
    }
}

extension TimePoint {
    static func at(_ day: Int, _ time: String) -> TimePoint {
        let parts = time.split(separator: ":").compactMap { Int($0) }
        return TimePoint(day: day, hour: parts[0], minute: parts[1])
    }
}

enum Moment {
    /// A moment in the week of Sunday 7 January 2024, as a clock in Istanbul (UTC+3) shows it.
    static func istanbul(_ day: Int, _ time: String) -> Date {
        let sunday = Date(timeIntervalSince1970: 1_704_585_600)
        return sunday.addingTimeInterval(TimeInterval((TimePoint.at(day, time).weekMinute - 180) * 60))
    }
}
