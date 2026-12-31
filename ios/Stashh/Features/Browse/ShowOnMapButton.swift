//
//  ShowOnMapButton.swift
//  Stashh
//

import SwiftUI

/// Takes the page's places to the map tab.
struct ShowOnMapButton: ToolbarContent {
    let places: [Place]
    let filters: PlaceFilters
    var tint = AppColor.accent
    @Environment(Router.self) private var router

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(.homeShowOnMap, systemImage: "map") {
                router.showOnMap(MapRequest(frame: .points(places.compactMap(\.location)), filters: filters))
            }
            .disabled(places.allSatisfy { $0.location == nil })
            .tint(tint)
        }
    }
}
