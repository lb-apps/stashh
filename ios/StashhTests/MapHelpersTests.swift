//
//  MapHelpersTests.swift
//  StashhTests
//

import Foundation
import Testing
@testable import Stashh

@Suite("Walking rings")
struct WalkingRingsTests {

    @Test("Round minutes that fit the zoom", arguments: [
        (width: 500.0, minutes: [1, 3]),
        (width: 1_000, minutes: [3, 5]),
        (width: 2_500, minutes: [5, 10, 15]),
        (width: 4_700, minutes: [15, 30]),
        (width: 6_000, minutes: [15, 30, 45]),
    ] as [(width: Double, minutes: [Int])])
    func fit(width: Double, minutes: [Int]) {
        #expect(WalkingRings.minutes(width: width) == minutes)
    }

    @Test("None when the map shows a whole city, or nothing yet", arguments: [0, 7_001, 40_000] as [Double])
    func none(width: Double) {
        #expect(WalkingRings.minutes(width: width).isEmpty)
    }

    @Test("Never none where there should be some")
    func noGaps() {
        for width in stride(from: 150.0, through: 7_000, by: 50) {
            #expect(!WalkingRings.minutes(width: width).isEmpty, "\(width) m")
        }
    }
}

@Suite("Neighbourhood maps")
struct AreaMapsTests {

    private let moda = [
        Coordinate(latitude: 40.980, longitude: 29.024),
        Coordinate(latitude: 40.982, longitude: 29.026),
        Coordinate(latitude: 40.984, longitude: 29.028),
    ]

    @Test("Centred on the places, whatever one stray says")
    func center() throws {
        let stray = Coordinate(latitude: 41.2, longitude: 28.7)
        let center = try #require(AreaMaps.center(of: moda + [stray]))
        #expect(abs(center.latitude - 40.982) < 0.0001)
        #expect(abs(center.longitude - 29.026) < 0.0001)
    }

    @Test("One place is its own centre, none has no map")
    func edges() {
        #expect(AreaMaps.center(of: [moda[0]]) == moda[0])
        #expect(AreaMaps.center(of: []) == nil)
    }
}

@MainActor
@Suite("Weather")
struct WeatherStoreTests {

    private let kadikoy = Coordinate(latitude: 40.99, longitude: 29.03)

    @Test("Asked once for one part of town, again somewhere else")
    func asksWhenNeeded() async {
        let source = WeatherSource()
        let store = WeatherStore(repository: source, areaNames: AreaNames())
        await store.refresh(at: kadikoy)
        await store.refresh(at: Coordinate(latitude: 40.991, longitude: 29.031))
        #expect(await source.asked == 1)
        #expect(store.current != nil)
        await store.refresh(at: Coordinate(latitude: 41.2, longitude: 29.03))
        #expect(await source.asked == 2)
    }

    @Test("A source that fails shows nothing and is left alone")
    func failure() async {
        let source = WeatherSource(fails: true)
        let store = WeatherStore(repository: source, areaNames: AreaNames())
        await store.refresh(at: kadikoy)
        await store.refresh(at: kadikoy)
        #expect(store.current == nil)
        #expect(await source.asked == 1)
    }

    @Test("The name follows every move, though the weather still holds")
    func names() async {
        let source = WeatherSource()
        let store = WeatherStore(repository: source, areaNames: AreaNames())
        await store.refresh(at: kadikoy)
        #expect(store.areaName == "40.99")
        await store.refresh(at: Coordinate(latitude: 41.0, longitude: 29.03))
        #expect(store.areaName == "41.0")
        #expect(await source.asked == 1)
    }

    @Test("A move that comes before the answer drops it")
    func overtaken() async {
        let store = WeatherStore(repository: WeatherSource(), areaNames: AreaNames())
        let early = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            await store.refresh(at: kadikoy)
        }
        await early.value
        #expect(store.current == nil)
        #expect(store.areaName == nil)
        await store.refresh(at: kadikoy)
        #expect(store.current != nil)
    }

    @Test("Gone when the map shows no one place")
    func noPlace() async {
        let store = WeatherStore(repository: WeatherSource(), areaNames: AreaNames())
        await store.refresh(at: kadikoy)
        await store.refresh(at: nil)
        #expect(store.current == nil)
        #expect(store.areaName == nil)
    }
}

/// Calls a place by its latitude.
private struct AreaNames: AreaNameRepositoryProtocol {
    func name(at coordinate: Coordinate) async -> String? { "\(coordinate.latitude)" }
}

private actor WeatherSource: WeatherRepositoryProtocol {
    private(set) var asked = 0
    private let fails: Bool

    init(fails: Bool = false) { self.fails = fails }

    func weather(at coordinate: Coordinate) async throws -> LocalWeather {
        asked += 1
        if fails { throw URLError(.userAuthenticationRequired) }
        let page = URL(filePath: "/")
        return LocalWeather(
            symbol: "sun.max.fill", condition: "Clear",
            temperature: .init(value: 24, unit: .celsius), feelsLike: .init(value: 25, unit: .celsius),
            hours: [], credit: .init(mark: page, page: page, name: "Weather")
        )
    }
}
