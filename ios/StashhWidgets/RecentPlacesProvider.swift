//
//  RecentPlacesProvider.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

struct RecentPlacesProvider: TimelineProvider {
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
