//
//  AreaScreen.swift
//  Stashh
//

import SwiftUI

/// A neighbourhood: its map on top, running under the bar, and its places below.
struct AreaScreen: View {
    let name: String
    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(Router.self) private var router

    private static let mapHeight: CGFloat = 340

    var body: some View {
        let places = library.index.places(inDistrict: name).nearestFirst(to: location.coordinate)
        PlacesPage(places: places, entry: .area, known: .area) {
            AreaMap(places: places)
                .frame(height: Self.mapHeight)
                .stretchesWhenPulled()
            Text(name)
                .textStyle(.display2)
                .foregroundStyle(AppColor.textPrimary)
                .padding(.horizontal, Spacing.gutter)
                .accessibilityAddTraits(.isHeader)
        }
        .ignoresSafeArea(edges: .top)
        .toolbar {
            ShowOnMapButton(places: places, filters: PlaceFilters())
        }
    }
}

private extension View {
    /// Pulled down, the header of a page stretches instead of leaving a gap above it.
    func stretchesWhenPulled() -> some View {
        visualEffect { content, proxy in
            let pull = max(0, proxy.frame(in: .scrollView).minY)
            return content.scaleEffect(1 + pull / proxy.size.height, anchor: .bottom)
        }
    }
}
