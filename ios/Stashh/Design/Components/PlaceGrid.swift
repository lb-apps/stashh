//
//  PlaceGrid.swift
//  Stashh
//

import SwiftUI

/// Places two to a row (one at accessibility text sizes), each opening its place.
struct PlaceGrid: View {
    let places: [Place]
    let entry: AnalyticsEvent.PlaceEntry
    var known: PlaceMeta.Known?
    /// The list these places are shown in, which each can be taken out of.
    var listId: String?
    /// In a sheet, which opens the place over itself; elsewhere the app does.
    var onOpen: ((Place) -> Void)?

    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize

    private var columns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: Spacing.xl, alignment: .top),
            count: typeSize.isAccessibilitySize ? 1 : 2
        )
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: Spacing.section) {
            ForEach(places) { place in
                PlaceTile(place: place, known: known) {
                    if let onOpen { onOpen(place) } else { router.open(place, entry: entry) }
                }
                .modifier(RemoveFromListMenu(placeId: place.id, listId: listId))
            }
        }
    }
}
