//
//  PlaceQuery.swift
//  Stashh
//

import AppIntents

struct PlaceQuery: EntityStringQuery {
    /// The system keeps this many names ready for Siri and the Shortcuts app.
    private static let suggested = 100

    @Dependency private var app: AppState

    func entities(for identifiers: [PlaceEntity.ID]) async throws -> [PlaceEntity] {
        let places = await app.openLibrary().index.byId
        return identifiers.compactMap { places[$0] }.map(PlaceEntity.init)
    }

    func entities(matching string: String) async throws -> [PlaceEntity] {
        await app.openLibrary().places.matching(string) { String(localized: $0.label) }
            .prefix(Self.suggested).map(PlaceEntity.init).withThumbnails()
    }

    func suggestedEntities() async throws -> [PlaceEntity] {
        await app.openLibrary().places.prefix(Self.suggested).map(PlaceEntity.init).withThumbnails()
    }
}
