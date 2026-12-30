//
//  NearbyPlacesWidget.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

/// The saved places closest to the person: three on the home screen, the nearest on the lock screen.
struct NearbyPlacesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NearbyPlaces", provider: NearbyPlacesProvider()) { entry in
            NearbyPlacesView(content: entry.content).widgetCard()
        }
        .configurationDisplayName(Text(.homeNearYou))
        .description(Text(.widgetNearbyDescription))
        .supportedFamilies([.systemMedium, .accessoryRectangular])
        .contentMarginsDisabled()
    }
}

// MARK: - Provider

private struct NearbyPlacesProvider: TimelineProvider {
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

        let nearest = saved.nearestFirst(to: here).prefix(family.placeCount).map { place in
            (place: place, detail: PlaceMeta.distance(from: here, to: place.location, locale: .current))
        }
        // The lock screen draws no photo.
        let places = family == .accessoryRectangular
            ? nearest.map { WidgetPlace(id: $0.place.id, name: $0.place.name, detail: $0.detail, category: $0.place.categoryGroup) }
            : await WidgetPlace.loaded(nearest)
        return PlacesEntry(date: .now, content: .places(places))
    }
}

// MARK: - View

private struct NearbyPlacesView: View {
    let content: PlacesEntry.Content

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch content {
        case .places(let places):
            if family == .systemMedium {
                PlaceRowOfTiles(places: places)
            } else if let place = places.first {
                NearestPlace(place: place).widgetURL(place.url)
            }
        case .empty:
            WidgetNotice(symbol: "square.and.arrow.up", text: .widgetEmpty)
        case .needsLocation:
            WidgetNotice(symbol: "location.fill", text: .widgetLocationOff)
        }
    }
}

/// On the lock screen, in the system's own type and single colour.
private struct NearestPlace: View {
    let place: WidgetPlace

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(place.name).font(.headline).lineLimit(2).widgetAccentable()
            if let distance = place.detail {
                Label(distance, systemImage: "location.fill")
                    .font(.system(.body, design: .rounded))
                    .labelIconToTitleSpacing(Spacing.xxs)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
