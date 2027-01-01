//
//  PlaceQueriesTests.swift
//  StashhTests
//

import Foundation
import Testing
@testable import Stashh

@Suite("Search")
struct SearchTests {

    @Test("Case, accents and the dotless ı do not matter, in any script", arguments: [
        ("Kadıköy", "kadikoy"), ("Café", "cafe"), ("İSTANBUL", "istanbul"), ("Şişli", "SISLI"),
        ("Кофейня", "кофейня"), ("東京カフェ", "東京"), ("Größe", "grosse"),
    ])
    func folds(text: String, query: String) {
        #expect(text.foldedForSearch.contains(query.foldedForSearch))
    }

    @Test("Matches name, neighbourhood, city and category name")
    func fields() {
        let place = Place.fixture(name: "Velvet Owl", district: "Kadıköy", city: "İstanbul", category: .bar)
        for query in ["owl", "KADI", "istanbul", "bar", "  velvet "] {
            #expect([place].matching(query, categoryName: { $0 == .bar ? "Bar" : "" }).count == 1, "\(query)")
        }
        #expect([place].matching("moda", categoryName: { _ in "" }).isEmpty)
        #expect([place].matching("  ", categoryName: { _ in "" }).count == 1)
    }
}

@Suite("Order, groups and distance")
struct OrderTests {
    private let kadikoy = Coordinate(latitude: 40.9903, longitude: 29.0275)
    private let taksim = Coordinate(latitude: 41.0366, longitude: 28.9850)

    @Test("Newest first; saves of the same moment keep their order")
    func newest() {
        let day = Date(timeIntervalSince1970: 86_400)
        let places = [
            Place.fixture(id: "a"), .fixture(id: "b", savedAt: day), .fixture(id: "c", savedAt: day),
        ]
        #expect(places.newestFirst().map(\.id) == ["b", "c", "a"])
    }

    @Test("Nearest first, places without a location last")
    func nearest() {
        let places = [Place.fixture(id: "none"), .fixture(id: "far", location: taksim), .fixture(id: "here", location: kadikoy)]
        #expect(places.nearestFirst(to: kadikoy).map(\.id) == ["here", "far", "none"])
    }

    @Test("Near you is what is within two kilometres, nearest first")
    func nearby() {
        let here = Coordinate(latitude: 40.99, longitude: 29.03)
        // A hundredth of a degree north is 1.1 km.
        let places = [
            Place.fixture(id: "edge", location: Coordinate(latitude: 41.007, longitude: 29.03)),
            Place.fixture(id: "past", location: Coordinate(latitude: 41.009, longitude: 29.03)),
            Place.fixture(id: "none"),
            Place.fixture(id: "near", location: Coordinate(latitude: 40.991, longitude: 29.03)),
        ]
        #expect(places.nearby(here).map(\.id) == ["near", "edge"])
    }

    @Test("Kadıköy to Taksim is about six kilometres")
    func distance() {
        #expect(abs(kadikoy.distance(to: taksim) - 6_270) < 100)
        #expect(kadikoy.distance(to: kadikoy) == 0)
    }

    @Test("Areas are largest first, and one without any location is left out")
    func areas() {
        let places = [
            Place.fixture(district: "Moda", location: kadikoy),
            .fixture(district: "Beyoğlu", location: taksim), .fixture(district: "Beyoğlu"),
            .fixture(district: "Nowhere"), .fixture(),
        ]
        #expect(places.areas(by: \.district).map(\.name) == ["Beyoğlu", "Moda"])
        #expect(places.areas(by: \.district).map(\.count) == [2, 1])
    }

    @Test("A place without a district counts for its city")
    func cityAsArea() {
        let athens = Place.fixture(city: "Athina", country: "Greece", location: kadikoy)
        let index = LibraryIndex(places: [athens, .fixture(district: "Moda", city: "İstanbul", country: "Türkiye", location: kadikoy)])
        #expect(Set(index.neighbourhoods.map(\.name)) == ["Athina", "Moda"])
        #expect(index.places(inArea: "Athina") == [athens])
    }

    @Test("Areas are found by name, city or country, in the person's language, give or take a letter", arguments: [
        ("moda", ["Moda"]), ("istanbul", ["Moda"]), ("yunan", ["Athina"]), ("Greece", ["Athina"]),
        ("Atina", ["Athina"]), ("atin", ["Athina"]), ("zzzz", []), ("  ", ["Athina", "Moda"]), ("mod", ["Moda"]), ("mxd", []),
    ] as [(String, Set<String>)])
    func areaSearch(query: String, names: Set<String>) {
        let found = twoCountries.matching(query) { CountryName.localized($0, in: Locale(identifier: "tr")) }
        #expect(Set(found.map(\.name)) == names)
    }

    @Test("Areas narrow to a country")
    func areaCountries() {
        #expect(Set(twoCountries.countries()) == ["Greece", "Türkiye"])
        #expect(twoCountries.matching("", in: ["Greece"], countryName: \.self).map(\.name) == ["Athina"])
        #expect(twoCountries.matching("moda", in: ["Greece"], countryName: \.self).isEmpty)
    }

    private var twoCountries: [Area] {
        [
            Place.fixture(city: "Athina", country: "Greece", location: kadikoy),
            .fixture(district: "Moda", city: "İstanbul", country: "Türkiye", location: kadikoy),
        ].areas(by: \.area)
    }

    @Test("Countries are said in the person's language, unknown ones as stored")
    func countryNames() {
        #expect(CountryName.localized("Greece", in: Locale(identifier: "tr")) == "Yunanistan")
        #expect(CountryName.localized("Türkiye", in: Locale(identifier: "fr")) == "Turquie")
        #expect(CountryName.localized("Nowhere", in: Locale(identifier: "tr")) == "Nowhere")
    }

    @Test("Distances read as people say them", arguments: [
        (4.0, "0 m"), (348.0, "350 m"), (970.0, "970 m"), (997.0, "1 km"), (2_140.0, "2,1 km"), (17_300.0, "17 km"),
    ])
    func formatted(meters: Double, expected: String) {
        let text = PlaceMeta.format(meters: meters, locale: Locale(identifier: "tr_TR"))
        #expect(text.replacing("\u{a0}", with: " ") == expected)
    }
}

@Suite("Filters")
struct FilterTests {
    private let monday = Moment.istanbul(1, "12:00")

    @Test("Map filters combine")
    func mapFilters() {
        let here = Coordinate(latitude: 41, longitude: 29)
        let match = Place.fixture(id: "match", location: here, category: .coffee, visitedAt: .now, listIds: ["l"])
        let places = [
            match,
            .fixture(location: here, category: .bar, visitedAt: .now, listIds: ["l"]),
            .fixture(location: here, category: .coffee, listIds: ["l"]),
            .fixture(location: Coordinate(latitude: 42, longitude: 29), category: .coffee, visitedAt: .now, listIds: ["l"]),
            .fixture(location: here, category: .coffee, visitedAt: .now),
        ]
        let filters = PlaceFilters(listId: "l", category: .coffee, visit: .been, distance: 1_000)
        #expect(filters.apply(to: places, origin: here) == [match])
        #expect(filters.apply(to: places, origin: nil).isEmpty, "Distance cannot be met without a position")
        #expect(PlaceFilters().apply(to: places, origin: nil).count == places.count)
    }

    @Test("Page filters combine, and unknown facts never match one that is set")
    func gridFilters() {
        let hours = [OpeningPeriod.from(1, "09:00", to: 1, "18:00")]
        let match = Place.fixture(district: "Moda", rating: 4.6, priceLevel: 2, hours: hours)
        let places = [match, .fixture(district: "Moda", rating: 4.4, priceLevel: 2, hours: hours), .fixture()]
        let filters = GridFilters(districts: ["Moda"], openNow: true, prices: [2], minRating: 4.5)
        #expect(filters.apply(to: places, now: monday) == [match])
    }

    @Test("A filter is offered only when it would narrow the page")
    func options() {
        let same = [Place.fixture(district: "Moda", rating: 4.7, priceLevel: 2), .fixture(district: "Moda", rating: 4.9, priceLevel: 2)]
        let none = GridFilters.Options(places: same, now: monday)
        #expect(none.categories.isEmpty && none.districts.isEmpty && none.prices.isEmpty)
        #expect(!none.rating && !none.openNow && !none.visit)

        let mixed = same + [.fixture(category: .bar, rating: 3, priceLevel: 1, visitedAt: .now)]
        let all = GridFilters.Options(places: mixed, now: monday)
        #expect(all.categories == [.food, .bar])
        #expect(all.districts == ["Moda"])
        #expect(all.prices == [1, 2])
        #expect(all.rating && all.visit)
    }
}

@Suite("List covers")
struct ListCoverTests {
    private func place(_ id: String, photo: Bool) -> Place {
        .fixture(id: id, thumbnailUrl: photo ? "https://example.com/\(id).jpg" : nil)
    }

    @Test("The first three places stand for a list, in their order")
    func firstThree() {
        let places = ["a", "b", "c", "d"].map { place($0, photo: true) }
        #expect(places.forCover().map(\.id) == ["a", "b", "c"])
    }

    @Test("One without a photo gives its turn to one that has it, and is used when nothing else is left")
    func photosFirst() {
        let places = [place("a", photo: false), place("b", photo: true), place("c", photo: false), place("d", photo: true)]
        #expect(places.forCover().map(\.id) == ["b", "d", "a"])
        #expect([place("a", photo: false)].forCover().map(\.id) == ["a"])
        #expect([Place]().forCover().isEmpty)
    }
}

@Suite("Map pins")
struct PinScaleTests {
    @Test("Pins shrink with the zoom, within bounds")
    func scales() {
        #expect(PinScale.at(longitudeSpan: 180) == 0.4)
        #expect(PinScale.at(longitudeSpan: 0.001) == 0.8)
        #expect(PinScale.at(longitudeSpan: 0.03) > PinScale.at(longitudeSpan: 0.3))
    }
}

@Suite("Backend dates")
struct BackendDateTests {
    @Test("Every form the backend sends is read", arguments: [
        "2026-12-30T11:02:13Z", "2026-12-30T11:02:13.890Z", "2026-12-30T11:02:13.890123+00:00", "2026-12-30T14:02:13+03:00",
    ])
    func parses(text: String) throws {
        let date = try #require(BackendDate.parse(text))
        #expect(abs(date.timeIntervalSince1970 - 1_798_628_533) < 1)
    }

    @Test("Anything else is not a date")
    func rejects() {
        #expect(BackendDate.parse("yesterday") == nil)
    }
}

@Suite("What the controls are bound to")
struct FilterBindingTests {

    @Test("The distance slider stops at each distance and ends at any")
    func distanceStops() {
        var filters = PlaceFilters()
        #expect(filters.distanceStop == Double(PlaceFilters.distances.count))
        for (position, distance) in PlaceFilters.distances.enumerated() {
            filters.distanceStop = Double(position)
            #expect(filters.distance == distance)
            #expect(filters.distanceStop == Double(position))
        }
        filters.distanceStop = Double(PlaceFilters.distances.count)
        #expect(!filters.isActive)
    }

    @Test("A toggle puts its value in the set and takes it out")
    func setContains() {
        var districts: Set = ["Moda"]
        districts[contains: "Galata"] = true
        #expect(districts == ["Moda", "Galata"])
        districts[contains: "Moda"] = false
        #expect(districts == ["Galata"])
        #expect(!districts[contains: "Moda"])
    }
}

@Suite("Home city")
struct HomeCityTests {
    private let athens = Coordinate(latitude: 37.98, longitude: 23.73)
    private let istanbul = Coordinate(latitude: 41.03, longitude: 28.98)

    @Test("The map opens on the city with the most places")
    func mostPlaces() {
        let index = LibraryIndex(places: [
            .fixture(id: "a", city: "Athens", location: athens),
            .fixture(id: "b", city: "Istanbul", location: istanbul),
            .fixture(id: "c", city: "Istanbul", location: istanbul),
        ])
        #expect(index.topCity == "Istanbul")
        #expect(index.homePoints == [istanbul, istanbul])
    }

    @Test("A home city without a single location falls back to every place")
    func noLocation() {
        let index = LibraryIndex(places: [
            .fixture(id: "a", city: "Athens", location: athens), .fixture(id: "b", city: "Istanbul"), .fixture(id: "c", city: "Istanbul"),
        ])
        #expect(index.homePoints == [athens])
    }
}
