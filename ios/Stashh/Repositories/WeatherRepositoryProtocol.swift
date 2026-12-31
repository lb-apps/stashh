//
//  WeatherRepositoryProtocol.swift
//  Stashh
//

import CoreLocation
import WeatherKit

protocol WeatherRepositoryProtocol: Sendable {
    func weather(at coordinate: Coordinate) async throws -> LocalWeather
}
