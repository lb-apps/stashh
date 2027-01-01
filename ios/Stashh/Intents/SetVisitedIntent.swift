//
//  SetVisitedIntent.swift
//  Stashh
//

import AppIntents

/// "Been there", from the snippet or a shortcut of the person's own.
struct SetVisitedIntent: AppIntent {
    static let title: LocalizedStringResource = "intent.visited"
    /// A locked iPhone may be in someone else's hand.
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @Parameter(title: "intent.place", requestValueDialog: "intent.whichPlace")
    var place: PlaceEntity
    @Parameter(title: "place.beenThere", default: true)
    var isVisited: Bool

    @Dependency private var app: AppState

    init() {}

    init(_ place: PlaceEntity, isVisited: Bool) {
        self.place = place
        self.isVisited = isVisited
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        let library = await app.openLibrary()
        guard await library.setVisited(place.id, isVisited) else {
            // Said here; not again the next time the app is opened.
            library.failure = nil
            throw IntentFailure.notSaved
        }
        return .result()
    }
}
