//
//  RecentPlacesWidget.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

/// The newest saves: one with its photo edge to edge, or three side by side.
struct RecentPlacesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RecentPlaces", provider: RecentPlacesProvider()) { entry in
            RecentPlacesView(content: entry.content).widgetCard()
        }
        .configurationDisplayName(Text(.homeSavedSpots))
        .description(Text(.widgetRecentDescription))
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

// MARK: - Provider

private struct RecentPlacesProvider: TimelineProvider {
    /// When to try again for a photo that did not load. Otherwise the app asks when something changes.
    private static let retry: TimeInterval = 60 * 60

    func placeholder(in context: Context) -> PlacesEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (PlacesEntry) -> Void) {
        let (count, isPreview) = (context.family.placeCount, context.isPreview)
        Task { completion(await entry(count: count).entry.orSample(inGallery: isPreview)) }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<PlacesEntry>) -> Void) {
        let count = context.family.placeCount
        Task {
            let (entry, isComplete) = await entry(count: count)
            completion(Timeline(entries: [entry], policy: isComplete ? .never : .after(.now + Self.retry)))
        }
    }

    private func entry(count: Int) async -> (entry: PlacesEntry, isComplete: Bool) {
        let newest = await LibrarySnapshotFile.sharedPlaces().newestFirst().prefix(count)
        guard !newest.isEmpty else { return (PlacesEntry(date: .now, content: .empty), true) }
        let places = await WidgetPlace.loaded(newest.map { ($0, $0.area) })
        let isComplete = zip(newest, places).allSatisfy { $0.thumbnailUrl == nil || $1.photo != nil }
        return (PlacesEntry(date: .now, content: .places(places)), isComplete)
    }
}

// MARK: - View

private struct RecentPlacesView: View {
    let content: PlacesEntry.Content

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch content {
        case .places(let places):
            if family == .systemMedium {
                PlaceRowOfTiles(places: places)
            } else if let place = places.first {
                NewestPlace(place: place).widgetURL(place.url)
            }
        case .empty, .needsLocation:
            WidgetNotice(symbol: "square.and.arrow.up", text: .widgetEmpty)
        }
    }
}

private struct NewestPlace: View {
    let place: WidgetPlace

    var body: some View {
        VStack(spacing: 0) {
            WidgetPhoto(place: place)
                .overlay(alignment: .bottomLeading) {
                    WidgetSticker(place: place, width: 32).offset(forward: Spacing.lg, y: Spacing.sm)
                }
                .zIndex(1)
            WidgetCaption(place: place)
                .padding(.horizontal, Spacing.xl)
                .padding(.top, Spacing.lg)
                .padding(.bottom, Spacing.lg)
        }
        .accessibilityElement(children: .combine)
    }
}
