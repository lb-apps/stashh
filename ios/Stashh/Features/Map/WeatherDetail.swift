//
//  WeatherDetail.swift
//  Stashh
//

import SwiftUI

/// The sky in words, how it feels, and the hours ahead.
struct WeatherDetail: View {
    let weather: LocalWeather

    private static let markHeight: CGFloat = 14

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            HStack(spacing: Spacing.lg) {
                WeatherSymbol(name: weather.symbol).font(.largeTitle)
                VStack(alignment: .leading, spacing: 0) {
                    Text(weather.condition).textStyle(.headline).foregroundStyle(AppColor.textPrimary)
                    Text(.weatherFeelsLike(weather.feelsLike.asWeather)).textStyle(.caption).foregroundStyle(AppColor.textSecondary)
                }
            }
            HStack(spacing: Spacing.lg) {
                ForEach(weather.hours) { hour in
                    VStack(spacing: Spacing.sm) {
                        Text(hour.date, format: .dateTime.hour())
                            .textStyle(.caption)
                            .foregroundStyle(AppColor.textSecondary)
                            .fixedSize()
                        WeatherSymbol(name: hour.symbol).font(.title3).frame(height: Spacing.section)
                        Text(hour.temperature.asWeather).textStyle(.numeralCaption).foregroundStyle(AppColor.textPrimary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            Link(destination: weather.credit.page) {
                AsyncImage(url: weather.credit.mark) { $0.resizable().scaledToFit() } placeholder: {
                    Text(weather.credit.name).textStyle(.caption)
                }
                .frame(height: Self.markHeight)
            }
            .tint(AppColor.textSecondary)
            .accessibilityLabel(Text(weather.credit.name))
        }
        .padding(Spacing.xxl)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
