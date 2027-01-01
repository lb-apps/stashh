//
//  PlaceEntity.swift
//  Stashh
//

import AppIntents
import CoreSpotlight

/// A saved place as the system knows it: in Spotlight, Siri and Shortcuts. Notes and tips stay in the
/// app.
struct PlaceEntity: PhotographedEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "intent.place"
    static let defaultQuery = PlaceQuery()

    let id: String
    @Property(title: "intent.name") var name: String
    let subtitle: String
    let photo: URL?
    private let place: Place
    var thumbnail: Data?

    init(_ place: Place) {
        id = place.id
        self.place = place
        subtitle = [place.area, String(localized: place.categoryGroup.label)].compactMap(\.self).joined(separator: " · ")
        photo = place.thumbnailUrl.flatMap(URL.init(string:))
        name = place.name
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(subtitle)", image: image)
    }

    var attributeSet: CSSearchableItemAttributeSet {
        let attributes = defaultAttributeSet
        attributes.displayName = name
        attributes.title = name
        attributes.contentDescription = subtitle
        attributes.keywords = [place.district, place.city, place.country, String(localized: place.categoryGroup.label)].compactMap(\.self)
        attributes.city = place.city
        attributes.thumbnailData = thumbnail
        attributes.addedDate = place.savedAt
        if let location = place.location {
            attributes.latitude = location.latitude as NSNumber
            attributes.longitude = location.longitude as NSNumber
            attributes.supportsNavigation = true
        }
        if let phone = place.phoneNumber {
            attributes.phoneNumbers = [phone]
            attributes.supportsPhoneCall = true
        }
        return attributes
    }
}
