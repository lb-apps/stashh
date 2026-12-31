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
