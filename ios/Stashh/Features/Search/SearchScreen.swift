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

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var query = ""

    /// How a group arrives and leaves while the person types.
    private var arrival: AnyTransition { reduceMotion ? .opacity : AnyTransition(.blurReplace) }

    var body: some View {
        // Nothing is searched for until something is typed.
        let results = query.allSatisfy(\.isWhitespace) ? nil : SearchResults(query: query, library: library, origin: location.coordinate)
        ScrollView {
            if let results {
                if results.isEmpty {
                    ContentUnavailableView.search(text: query)
                        .padding(.top, Spacing.giant)
                        .transition(arrival)
                } else {
                    groups(of: results)
                }
            } else {
                PageSection(title: .homeTypes) {
                    CategoryGrid(categories: library.index.categories) { router.open($0, entry: .search) }
                }
                .padding(.vertical, Spacing.xl)
                .transition(arrival)
            }
        }
        // Groups come and go, and what stays slides to its new place.
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.soft), value: results?.shown)
        .navigationTitle(Text(.tabSearch))
        // Said outright: left to itself, the field of a search tab moves between iOS 26 and 27.
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(.searchPrompt))
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .scrollDismissesKeyboard(.immediately)
        .pageBackground()
    }

    private func groups(of results: SearchResults) -> some View {
        LazyVStack(alignment: .leading, spacing: Spacing.huge) {
            if !results.places.isEmpty {
                PageSection(title: .searchGroupPlaces, isEdgeToEdge: true) {
                    PlaceRail(places: results.places, surface: "search", entry: .search)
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

// MARK: - SearchResults

struct SearchResults {
    let places: [Place]
    let lists: [PlaceList]
    let categories: [CategoryCount]
    let neighbourhoods: [Area]
    let cities: [Area]

    /// What is on screen, in order.
    var shown: [String] {
        places.map(\.id) + lists.map(\.id) + categories.map(\.category.rawValue) + neighbourhoods.map(\.name) + cities.map(\.name)
    }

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
