//
//  SearchResults.swift
//  Stashh
//

import SwiftUI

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
