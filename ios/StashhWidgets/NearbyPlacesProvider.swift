//
//  NearbyPlacesProvider.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

struct NearbyPlacesProvider: TimelineProvider {
    /// People move; the system decides how much of this it grants.
    private static let refresh: TimeInterval = 20 * 60

    func placeholder(in context: Context) -> PlacesEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (PlacesEntry) -> Void) {
        let (family, isPreview) = (context.family, context.isPreview)
        Task { completion(await entry(for: family).orSample(inGallery: isPreview)) }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<PlacesEntry>) -> Void) {
        let family = context.family
        Task { completion(Timeline(entries: [await entry(for: family)], policy: .after(.now + Self.refresh))) }
    }

    private func entry(for family: WidgetFamily) async -> PlacesEntry {
        let saved = await LibrarySnapshotFile.sharedPlaces().filter { $0.location != nil }
        guard !saved.isEmpty else { return PlacesEntry(date: .now, content: .empty) }
        guard let here = await WidgetLocation().current() else { return PlacesEntry(date: .now, content: .needsLocation) }

        let nearby = saved.nearby(here)
        guard !nearby.isEmpty else { return PlacesEntry(date: .now, content: .nothingNearby) }

        let nearest = nearby.prefix(family.placeCount).map { place in
            (place: place, detail: PlaceMeta.distance(from: here, to: place.location, locale: .current))
        }
        // The lock screen draws no photo.
        let places = family == .accessoryRectangular
            ? nearest.map { WidgetPlace(id: $0.place.id, name: $0.place.name, detail: $0.detail, category: $0.place.categoryGroup) }
            : await WidgetPlace.loaded(nearest)
        return PlacesEntry(date: .now, content: .places(places))
    }
}
