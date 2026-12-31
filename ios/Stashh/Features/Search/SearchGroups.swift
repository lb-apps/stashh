//
//  SearchGroups.swift
//  Stashh
//

import SwiftUI

/// What a search found, grouped by what matched.
struct SearchGroups: View {
    let results: SearchResults
    @Binding var query: String

    @Environment(LibraryStore.self) private var library
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var arrival: AnyTransition { reduceMotion ? .opacity : AnyTransition(.blurReplace) }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: Spacing.huge) {
            if !results.places.isEmpty {
                PageSection(title: .searchGroupPlaces, isEdgeToEdge: true) {
                    PlaceRail(places: results.places, entry: .search)
                }
                .transition(arrival)
            }
            if !results.lists.isEmpty {
                PageSection(title: .searchGroupLists) {
                    VStack(spacing: Spacing.xl) {
                        ForEach(results.lists) { list in
                            ListStackRow(list: list, places: library.index.places(inList: list.id)) {
                                router.open(list, entry: .search)
                            }
                        }
                    }
                }
                .transition(arrival)
            }
            if !results.categories.isEmpty {
                PageSection(title: .homeTypes, isEdgeToEdge: true) {
                    CategoryRail(categories: results.categories) { router.open($0, entry: .search) }
                }
                .transition(arrival)
            }
            if !results.neighbourhoods.isEmpty {
                PageSection(title: .homeNeighbourhoods, isEdgeToEdge: true) {
                    AreaRail(areas: results.neighbourhoods) { router.open($0, entry: .search) }
                }
                .transition(arrival)
            }
            if !results.cities.isEmpty {
                PageSection(title: .searchGroupCities, isEdgeToEdge: true) {
                    // A city has no page of its own: it narrows the search to its places.
                    AreaRail(areas: results.cities) { query = $0.name }
                }
                .transition(arrival)
            }
        }
        .padding(.vertical, Spacing.xl)
    }
}
