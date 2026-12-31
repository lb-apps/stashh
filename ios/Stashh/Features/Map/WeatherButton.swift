//
//  WeatherButton.swift
//  Stashh
//

import SwiftUI

/// Which part of the map this is, its sky and its temperature; a tap opens the next hours.
struct WeatherButton: View {
    let weather: LocalWeather
    let areaName: String?
    @State private var isOpen = false

    var body: some View {
        Button { isOpen = true } label: {
            HStack(spacing: Spacing.xs) {
                WeatherSymbol(name: weather.symbol).font(.title3)
                if let areaName {
                    Text(areaName)
                        .textStyle(.label)
                        .foregroundStyle(AppColor.textPrimary)
                        .lineLimit(1)
                        .contentTransition(.opacity)
                }
                Text(weather.temperature.asWeather)
                    .textStyle(.label)
                    .foregroundStyle(areaName == nil ? AppColor.textPrimary : AppColor.textSecondary)
                    .contentTransition(.numericText())
                    .fixedSize()
            }
            .frame(minHeight: Spacing.section)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(.weatherTitle))
        .accessibilityValue(Text([areaName, weather.condition, weather.temperature.asWeather].compactMap(\.self), format: .list(type: .and, width: .narrow)))
        .accessibilityAddTraits(.isButton)
        .popover(isPresented: $isOpen, arrowEdge: .top) {
            WeatherDetail(weather: weather).presentationCompactAdaptation(.popover)
        }
    }
}

/// The sky in words, how it feels, and the hours ahead.
private struct WeatherDetail: View {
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

private struct WeatherSymbol: View {
    let name: String

    /// A multicolour moon is white, and lost on light glass.
    private var isNight: Bool { name.hasPrefix("moon") }

    var body: some View {
        Image(systemName: name)
            .symbolRenderingMode(isNight ? .hierarchical : .multicolor)
            .foregroundStyle(AppColor.accent)
            // The clouds of a multicolour symbol are white.
            .elevation(.thumb)
            .contentTransition(.symbolEffect(.replace))
            .accessibilityHidden(true)
    }
}

private extension Measurement<UnitTemperature> {
    /// "24°", in the unit the person's phone uses.
    var asWeather: String {
        formatted(.measurement(width: .narrow, usage: .weather, hidesScaleName: true, numberFormatStyle: .number.precision(.fractionLength(0))))
    }
}
