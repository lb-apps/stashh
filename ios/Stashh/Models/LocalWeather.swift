//
//  LocalWeather.swift
//  Stashh
//

import Foundation

/// The weather where the person is, now and for the hours they might go out in.
struct LocalWeather: Sendable, Equatable {

    struct Hour: Sendable, Equatable, Identifiable {
        let date: Date
        let symbol: String
        let temperature: Measurement<UnitTemperature>
        var id: Date { date }
    }

    /// Whose data it is: the source asks for its mark and a link beside its weather.
    struct Credit: Sendable, Equatable {
        let mark: URL
        let page: URL
        let name: String
    }

    /// The SF Symbol for the sky.
    let symbol: String
    /// The sky in words, in the person's language.
    let condition: String
    let temperature: Measurement<UnitTemperature>
    let feelsLike: Measurement<UnitTemperature>
    let hours: [Hour]
    let credit: Credit
}
