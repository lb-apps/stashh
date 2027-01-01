//
//  NearbyPlacesIntent.swift
//  Stashh
//

import AppIntents

/// "What's near me in Stashh?", answered without opening the app.
struct NearbyPlacesIntent: AppIntent {
    static let title: LocalizedStringResource = "intent.nearby"
    static let description = IntentDescription("intent.nearby.description")

    private static let shown = 3

    @Dependency private var app: AppState

    @MainActor
    func perform() async throws -> some ProvidesDialog & ShowsSnippetIntent {
        let library = await app.openLibrary()
        guard app.isSignedIn else { throw IntentFailure.signedOut }
        let places = library.places.filter { $0.location != nil }
        guard !places.isEmpty else { throw IntentFailure.nothingSaved }
        guard let here = await app.location.fix() else {
            throw app.location.isAllowed ? IntentFailure.locationNotFound : .needsLocation
        }

        let nearest = Array(places.nearby(here).prefix(Self.shown))
        guard !nearest.isEmpty else { throw IntentFailure.nothingNearby }
        let distance = PlaceMeta.distance(from: here, to: nearest[0].location, locale: .current) ?? ""
        return .result(
            dialog: IntentDialog(.intentNearest(nearest[0].name, distance)),
            snippetIntent: NearbySnippetIntent(places: nearest.map(PlaceEntity.init), here: here)
        )
    }
}
