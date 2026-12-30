//
//  SearchScreen.swift
//  Stashh
//

import SwiftUI

/// Search across everything saved, grouped by what matched. Before anything is typed, the
/// categories are a way in.
struct SearchScreen: View {
    @Environment(LibraryStore.self) private var library
    @Environment(LocationStore.self) private var location
    @Environment(Router.self) private var router

    @State private var query = ""

    var body: some View {
        ScrollView {
            if query.trimmingCharacters(in: .whitespaces).isEmpty {
                PageSection(title: .homeTypes) {
                    CategoryGrid(categories: library.index.categories) { router.open($0, entry: .search) }
                }
                .padding(.vertical, Spacing.xl)
            } else {
                results
            }
        }
        .navigationTitle(Text(.tabSearch))
        // Said outright: left to itself, the field of a search tab moves between iOS 26 and 27.
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(.searchPrompt))
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .scrollDismissesKeyboard(.immediately)
        .pageBackground()
    }

    @ViewBuilder private var results: some View {
        let results = SearchResults(query: query, library: library, origin: location.coordinate)
        if results.isEmpty {
            ContentUnavailableView {
                Label { Text(.searchNoResults) } icon: { Image(systemName: "magnifyingglass") }
            } description: {
                Text(.searchNoResultsHint)
            }
            .padding(.top, Spacing.giant)
        } else {
            LazyVStack(alignment: .leading, spacing: Spacing.huge) {
                if !results.places.isEmpty {
                    PageSection(title: .searchGroupPlaces, meta: .commonPlaces(results.places.count), isEdgeToEdge: true) {
                        PlaceRail(places: results.places, surface: "search", entry: .search)
                    }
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
                }
                if !results.categories.isEmpty {
                    PageSection(title: .homeTypes, isEdgeToEdge: true) {
                        CategoryRail(categories: results.categories) { router.open($0, entry: .search) }
                    }
                }
                if !results.neighbourhoods.isEmpty {
                    PageSection(title: .homeNeighbourhoods, isEdgeToEdge: true) {
                        AreaRail(areas: results.neighbourhoods) { router.open($0, entry: .search) }
                    }
                }
                if !results.cities.isEmpty {
                    PageSection(title: .searchGroupCities, isEdgeToEdge: true) {
                        // A city has no page of its own: it narrows the search to its places.
                        AreaRail(areas: results.cities) { query = $0.name }
                    }
                }
            }
            .padding(.vertical, Spacing.xl)
        }
    }
}

// MARK: - SearchResults

struct SearchResults {
    let places: [Place]
    let lists: [PlaceList]
    let categories: [CategoryCount]
    let neighbourhoods: [Area]
    let cities: [Area]

    var isEmpty: Bool {
        places.isEmpty && lists.isEmpty && categories.isEmpty && neighbourhoods.isEmpty && cities.isEmpty
    }

    @MainActor
    init(query: String, library: LibraryStore, origin: Coordinate?) {
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines).foldedForSearch
        func hit(_ text: String) -> Bool { text.foldedForSearch.contains(key) }
        let names = Dictionary(uniqueKeysWithValues: PlaceCategory.allCases.map { ($0, String(localized: $0.label)) })

        places = library.places.matching(query) { names[$0] ?? "" }.nearestFirst(to: origin)
        lists = library.lists.filter { hit($0.title) }
        categories = library.index.categories.filter { hit(names[$0.category] ?? "") }
        neighbourhoods = library.index.neighbourhoods.filter { hit($0.name) }
        // The city already typed in full has nothing left to narrow.
        cities = library.index.cities.filter { hit($0.name) && $0.name.foldedForSearch != key }
    }
}
