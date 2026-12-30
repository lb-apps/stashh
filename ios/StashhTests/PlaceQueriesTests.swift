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

@Suite("Map pins")
struct PinLayoutTests {
    private let center = Coordinate(latitude: 41, longitude: 29)

    private func pins(_ places: [Place], span: Double = 0.1, selected: String? = nil) -> [MapPin] {
        PinLayout.pins(for: places, center: center, span: (span, span), width: 400, selected: selected)
    }

    private func place(_ id: String, east degrees: Double) -> Place {
        .fixture(id: id, location: Coordinate(latitude: 41, longitude: 29 + degrees))
    }

    @Test("Close pins become one; zoomed in they part")
    func merges() {
        let places = [place("a", east: 0), place("b", east: 0.002)]
        #expect(pins(places).map(\.places.count) == [2])
        #expect(pins(places, span: 0.01).map(\.places.count) == [1, 1])
    }

    @Test("The selected place is never folded into a group, and is drawn last")
    func selected() {
        let result = pins([place("a", east: 0), place("b", east: 0.001), place("c", east: 0.002)], selected: "a")
        #expect(result.last?.id == "a")
        #expect(result.last?.places.count == 1)
        #expect(result.flatMap(\.places).count == 3)
    }

    @Test("Only what is on screen, or just past it, is drawn")
    func culls() {
        #expect(pins([place("in", east: 0.06), place("out", east: 0.2), .fixture()]).map(\.id) == ["in"])
    }

    @Test("The date line is not an edge")
    func dateLine() {
        let fiji = Place.fixture(id: "fiji", location: Coordinate(latitude: -17, longitude: -179.99))
        let result = PinLayout.pins(
            for: [fiji], center: Coordinate(latitude: -17, longitude: 179.99), span: (0.1, 0.1), width: 400, selected: nil
        )
        #expect(result.count == 1)
    }

    @Test("Pins shrink with the zoom, within bounds")
    func scales() {
        #expect(PinLayout.scale(longitudeSpan: 180) == 0.4)
        #expect(PinLayout.scale(longitudeSpan: 0.001) == 0.8)
        #expect(PinLayout.scale(longitudeSpan: 0.03) > PinLayout.scale(longitudeSpan: 0.3))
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
