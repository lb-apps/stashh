//
//  WeatherSymbol.swift
//  Stashh
//

import SwiftUI

struct WeatherSymbol: View {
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
