//
//  PlaceMeta.swift
//  Stashh
//

import Foundation

/// What a card, tile or row says about a place beyond its name. Absent facts are `nil` and not drawn.
struct PlaceMeta {

    /// What the screen around a place already says about it: a neighbourhood's page, or a category's.
    enum Known { case area, category }

    let subtitle: String
    let rating: String?
    let reviews: String?
    let price: String?
    let distance: String?

    init(_ place: Place, origin: Coordinate?, locale: Locale, known: Known? = nil) {
        let price = Self.price(place.priceLevel)
        let category = String(localized: place.categoryGroup.label)
        let parts: [String?] = switch known {
        case .area: [category, price]
        case .category: [place.area, price]
        case nil: [place.area, category]
        }
        subtitle = parts.compactMap(\.self).joined(separator: " · ")
        rating = place.rating.map { $0.formatted(.number.precision(.fractionLength(1)).locale(locale)) }
        reviews = place.rating == nil ? nil : place.ratingCount.flatMap { count in
            count > 0 ? count.formatted(.number.notation(.compactName).precision(.fractionLength(0...1)).locale(locale)) : nil
        }
        self.price = price
        distance = Self.distance(from: origin, to: place.location, locale: locale)
    }

    /// "Rated 4.6, 1.2K reviews", for VoiceOver.
    var ratingLabel: String? {
        guard let rating else { return nil }
        return String(localized: reviews.map { .placeRatedWithCount(rating, $0) } ?? .placeRated(rating))
    }

    // MARK: Formatting

    /// Google's price level 1–4 as currency marks; `nil` when unknown or free.
    static func price(_ level: Int?) -> String? {
        guard let level, (1...4).contains(level) else { return nil }
        return String(repeating: String(localized: .placePriceMark), count: level)
    }

    static func distance(from origin: Coordinate?, to location: Coordinate?, locale: Locale) -> String? {
        guard let origin, let location else { return nil }
        return format(meters: origin.distance(to: location), locale: locale)
    }

    /// "350 m", "2,1 km", or feet and miles where the locale uses them.
    static func format(meters: Double, locale: Locale) -> String {
        let distance = Measurement(value: meters, unit: UnitLength.meters)
        guard locale.measurementSystem == .metric else {
            return distance.formatted(.measurement(width: .abbreviated, usage: .road).locale(locale))
        }
        // The system switches to "0,97 km" short of a kilometre; people say 970 m.
        let isShort = meters < 995
        let digits: FloatingPointFormatStyle<Double> = isShort
            ? .number.rounded(increment: 10)
            : .number.precision(.fractionLength(0...(meters < 10_000 ? 1 : 0)))
        return (isShort ? distance : distance.converted(to: .kilometers))
            .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: digits).locale(locale))
    }
}
