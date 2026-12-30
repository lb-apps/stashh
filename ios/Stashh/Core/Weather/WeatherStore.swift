//
//  WeatherStore.swift
//  Stashh
//

import Foundation
import Observation
import os

/// The weather and the name of the part of the map somebody looks at. It is an extra: when the
/// weather cannot be had, nothing is shown and nothing is said.
@MainActor
@Observable
final class WeatherStore {

    private(set) var current: LocalWeather?
    /// What the place it is the weather of is called.
    private(set) var areaName: String?

    /// Weather older than this is asked for again.
    private static let lifetime = Duration.seconds(30 * 60)
    /// The same weather holds this far around, in metres.
    private static let reach = 5_000.0

    private let repository: any WeatherRepositoryProtocol
    private let areaNames: any AreaNameRepositoryProtocol
    @ObservationIgnored private var asked: (at: ContinuousClock.Instant, coordinate: Coordinate)?

    init(repository: any WeatherRepositoryProtocol, areaNames: any AreaNameRepositoryProtocol) {
        self.repository = repository
        self.areaNames = areaNames
    }

    /// The name follows every move; the weather is asked for when there is none yet, when it is old, or
    /// when the map is somewhere else. Both change together, so a name never stands beside another
    /// place's weather. A move that comes before the answer cancels it.
    func refresh(at coordinate: Coordinate?) async {
        guard let coordinate else {
            current = nil
            areaName = nil
            asked = nil
            return
        }
        async let name = areaNames.name(at: coordinate)
        let isKnown = holds(at: coordinate)
        let weather = isKnown ? current : await load(at: coordinate)
        let nextName = await name
        guard !Task.isCancelled else { return }
        // A failed answer counts too, so a source that is down is not asked on every move.
        if !isKnown { asked = (.now, coordinate) }
        current = weather
        areaName = nextName
    }

    private func holds(at coordinate: Coordinate) -> Bool {
        guard let asked else { return false }
        return asked.at.duration(to: .now) < Self.lifetime && asked.coordinate.distance(to: coordinate) < Self.reach
    }

    private func load(at coordinate: Coordinate) async -> LocalWeather? {
        do {
            return try await repository.weather(at: coordinate)
        } catch {
            guard !Task.isCancelled else { return nil }
            // The code alone: a message could say which place it was.
            let failure = error as NSError
            Log.weather.notice("No weather: \(failure.domain, privacy: .public) \(failure.code)")
            return nil
        }
    }
}
