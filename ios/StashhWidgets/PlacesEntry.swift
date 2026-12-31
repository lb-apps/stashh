//
//  PlacesEntry.swift
//  StashhWidgets
//

import WidgetKit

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
