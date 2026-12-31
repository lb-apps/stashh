//
//  WidgetPlace.swift
//  StashhWidgets
//

import UIKit
import WidgetKit

// MARK: - WidgetPlace

/// A saved place as a widget draws it. A widget cannot load anything once it is on screen, so the
/// photo comes with it.
struct WidgetPlace: Identifiable, Sendable {
    let id: String
    let name: String
    /// The neighbourhood, or how far it is.
    let detail: String?
    let category: PlaceCategory
    var photo: UIImage?

    var url: URL? { PlaceLink(placeId: id).url }
}

extension WidgetPlace {
    /// Longest side a widget draws a photo at, in pixels.
    private static let photoPixels = 520

    /// The place with its photo, or its category's art when there is none or it did not load.
    static func loaded(_ place: Place, detail: String?) async -> WidgetPlace {
        var result = WidgetPlace(id: place.id, name: place.name, detail: detail, category: place.categoryGroup)
        if let url = place.thumbnailUrl.flatMap(URL.init(string:)) {
            result.photo = try? await ImagePipeline.shared.image(for: url, maxPixels: photoPixels)
        }
        return result
    }

    /// Loads side by side, in the order given.
    static func loaded(_ places: [(place: Place, detail: String?)]) async -> [WidgetPlace] {
        await withTaskGroup { group in
            for (position, item) in places.enumerated() {
                group.addTask { (position, await loaded(item.place, detail: item.detail)) }
            }
            return await group.reduce(into: []) { $0.append($1) }.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }

    /// What the gallery and the first draw show before there is a library.
    static let samples = [PlaceCategory.coffee, .food, .rooftop].map {
        WidgetPlace(id: $0.rawValue, name: String(localized: $0.label), detail: nil, category: $0)
    }
}

// MARK: - PlacesEntry

struct PlacesEntry: TimelineEntry {
    enum Content: Sendable {
        case places([WidgetPlace])
        /// Nothing saved, or nobody signed in.
        case empty
        case needsLocation
    }

    let date: Date
    let content: Content

    static let sample = PlacesEntry(date: .now, content: .places(WidgetPlace.samples))

    /// In the gallery an empty library shows what the widget looks like instead.
    func orSample(inGallery isPreview: Bool) -> PlacesEntry {
        if case .places = content { return self }
        return isPreview ? .sample : self
    }
}

// MARK: - Library

extension LibrarySnapshotFile {
    /// Every place in the app's own copy of the library, as the app last saw it.
    static func sharedPlaces() async -> [Place] {
        await LibrarySnapshotFile(directory: AppGroup.folder).latest()?.places ?? []
    }
}

extension WidgetFamily {
    /// How many places fit.
    var placeCount: Int { self == .systemMedium ? 3 : 1 }
}
