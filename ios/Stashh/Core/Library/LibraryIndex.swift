//
//  LibraryIndex.swift
//  Stashh
//

import Foundation

/// Everything the screens derive from the saved places, worked out once per change of the library
/// instead of on every render.
struct LibraryIndex: Sendable {
    let newest: [Place]
    let byId: [String: Place]
    let categories: [CategoryCount]
    /// Cities among them: in some countries, as Greece, Google names no district.
    let neighbourhoods: [Area]
    let cities: [Area]
    /// The city most of the places are in.
    let topCity: String?
    /// Where they are: a library with one place abroad does not open on two continents.
    let homePoints: [Coordinate]
    let withPhoto: [Place]
    private let byList: [String: [Place]]
    private let byCategory: [PlaceCategory: [Place]]
    private let byArea: [String: [Place]]

    init(places: [Place]) {
        newest = places.newestFirst()
        byId = Dictionary(newest.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        categories = newest.categories()
        neighbourhoods = newest.areas(by: \.area)
        cities = newest.areas(by: \.city)
        let topCity = newest.counted(by: \.city).first?.key
        self.topCity = topCity
        let inTopCity = newest.filter { $0.city == topCity }.compactMap(\.location)
        homePoints = inTopCity.isEmpty ? newest.compactMap(\.location) : inTopCity
        withPhoto = newest.filter { $0.thumbnailUrl != nil }
        byList = newest.reduce(into: [:]) { result, place in
            for id in place.listIds { result[id, default: []].append(place) }
        }
        byCategory = Dictionary(grouping: newest, by: \.categoryGroup)
        byArea = Dictionary(grouping: newest.filter { $0.area != nil }, by: { $0.area ?? "" })
    }

    /// Newest saved first.
    func places(inList id: String) -> [Place] { byList[id] ?? [] }
    func places(in category: PlaceCategory) -> [Place] { byCategory[category] ?? [] }
    func places(inArea name: String) -> [Place] { byArea[name] ?? [] }
}
