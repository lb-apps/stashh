//
//  WeatherStore.swift
//  Stashh
//

import Foundation
import Observation
import os

/// The weather where the person is, while somebody looks at it. It is an extra: when it cannot be
/// had, nothing is shown and nothing is said.
@MainActor
@Observable
final class WeatherStore {

    private(set) var current: LocalWeather?

    /// Weather older than this is asked for again.
    private static let lifetime = Duration.seconds(30 * 60)
    /// The same weather holds this far around, in metres.
    private static let reach = 5_000.0

    private let repository: any WeatherRepositoryProtocol
    @ObservationIgnored private var asked: (at: ContinuousClock.Instant, coordinate: Coordinate)?

    init(repository: any WeatherRepositoryProtocol) {
        self.repository = repository
    }

    /// Asks when there is none yet, when it is old, or when the person is somewhere else. A failed
    /// answer counts too, so a source that is down is not asked on every step.
    func refresh(at coordinate: Coordinate?) async {
        guard let coordinate else {
            current = nil
            asked = nil
            return
        }
        if let asked, asked.at.duration(to: .now) < Self.lifetime, asked.coordinate.distance(to: coordinate) < Self.reach { return }
        asked = (.now, coordinate)
        // Its own task: the screen's ends with every step the person takes, and would take the answer with it.
        await Task { await load(at: coordinate) }.value
    }

    private func load(at coordinate: Coordinate) async {
        do {
            current = try await repository.weather(at: coordinate)
        } catch {
            current = nil
            // The code alone: a message could say where the person is.
            let failure = error as NSError
            Log.weather.notice("No weather: \(failure.domain, privacy: .public) \(failure.code)")
        }
    }
}
