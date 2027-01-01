//
//  NearbySnippetIntent.swift
//  Stashh
//

import AppIntents
import SwiftUI

/// Draws the nearest places. The system runs it again after each tap in it, so it reads them afresh.
struct NearbySnippetIntent: SnippetIntent {
    static let title: LocalizedStringResource = "intent.nearby"
    static let isDiscoverable = false

    @Parameter(title: "intent.place") var places: [PlaceEntity]
    @Parameter(title: "intent.latitude") var latitude: Double
    @Parameter(title: "intent.longitude") var longitude: Double

    @Dependency private var app: AppState

    init() {}

    init(places: [PlaceEntity], here: Coordinate) {
        self.places = places
        latitude = here.latitude
        longitude = here.longitude
    }

    @MainActor
    func perform() async throws -> some ShowsSnippetView {
        let library = await app.openLibrary()
        let here = Coordinate(latitude: latitude, longitude: longitude)
        let rows = await NearbySnippetRow.loaded(places.compactMap { library.place($0.id) }, here: here)
        return .result(view: NearbySnippet(rows: rows))
    }
}
