//
//  WeatherRepository.swift
//  Stashh
//

import CoreLocation
import WeatherKit

protocol WeatherRepositoryProtocol: Sendable {
    func weather(at coordinate: Coordinate) async throws -> LocalWeather
}

/// Apple Weather. Needs the WeatherKit capability on the app's identifier.
struct AppleWeatherRepository: WeatherRepositoryProtocol {

    private static let hours = 6

    func weather(at coordinate: Coordinate) async throws -> LocalWeather {
        let service = WeatherService.shared
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        async let conditions = service.weather(for: location, including: .current, .hourly)
        async let attribution = service.attribution
        let (current, hourly) = try await conditions
        let credit = try await attribution
        return LocalWeather(
            symbol: Self.filled(current.symbolName),
            condition: current.condition.description,
            temperature: current.temperature,
            feelsLike: current.apparentTemperature,
            hours: hourly.forecast.filter { $0.date > .now }.prefix(Self.hours).map {
                LocalWeather.Hour(date: $0.date, symbol: Self.filled($0.symbolName), temperature: $0.temperature)
            },
            credit: LocalWeather.Credit(
                mark: credit.combinedMarkLightURL, page: credit.legalPageURL, name: credit.serviceName
            )
        )
    }

    /// WeatherKit names the outlined symbols; wind and fog have no filled one.
    private static func filled(_ symbol: String) -> String {
        ["wind", "snowflake", "tornado", "hurricane"].contains(symbol) ? symbol : "\(symbol).fill"
    }
}
