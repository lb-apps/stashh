//
//  PremiumPeriod.swift
//  Stashh
//

import Foundation

/// Premium's two prices, the one most people keep first.
enum PremiumPeriod: String, Sendable, CaseIterable, Identifiable {
    case yearly, monthly

    var id: Self { self }
}
