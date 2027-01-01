//
//  ListEntity.swift
//  Stashh
//

import AppIntents
import CoreSpotlight

/// A list as the system knows it: in Spotlight, Siri and Shortcuts.
struct ListEntity: PhotographedEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "intent.list"
    static let defaultQuery = ListQuery()

    let id: String
    @Property(title: "intent.name") var name: String
    /// Of its first place that has one.
    let photo: URL?
    var thumbnail: Data?

    init(_ list: PlaceList, places: [Place]) {
        id = list.id
        photo = places.forCover().first?.thumbnailUrl.flatMap(URL.init(string:))
        name = list.title
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)", subtitle: "intent.list",
            image: image ?? .init(systemName: "rectangle.stack.fill")
        )
    }

    var attributeSet: CSSearchableItemAttributeSet {
        let attributes = defaultAttributeSet
        attributes.displayName = name
        attributes.title = name
        attributes.contentDescription = String(localized: .intentList)
        attributes.thumbnailData = thumbnail
        return attributes
    }
}
