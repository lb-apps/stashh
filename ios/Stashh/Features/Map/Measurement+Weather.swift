//
//  Measurement+Weather.swift
//  Stashh
//

import SwiftUI

extension Measurement<UnitTemperature> {
    /// "24°", in the unit the person's phone uses.
    var asWeather: String {
        formatted(.measurement(width: .narrow, usage: .weather, hidesScaleName: true, numberFormatStyle: .number.precision(.fractionLength(0))))
    }
}
