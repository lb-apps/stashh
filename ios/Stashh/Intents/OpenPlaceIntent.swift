//
//  OpenPlaceIntent.swift
//  Stashh
//

import AppIntents

/// What a tap on a place in Spotlight does, and "Open … in Stashh".
struct OpenPlaceIntent: OpenIntent {
    static let title: LocalizedStringResource = "intent.openPlace"

    @Parameter(title: "intent.place", requestValueDialog: "intent.whichPlace")
    var target: PlaceEntity

    @Dependency private var app: AppState

    init() {}

    init(_ place: PlaceEntity) { target = place }

    func perform() async throws -> some IntentResult {
        await app.show(placeId: target.id, entry: .system)
        return .result()
    }
}
