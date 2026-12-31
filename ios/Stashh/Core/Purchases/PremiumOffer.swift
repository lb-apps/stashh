//
//  PremiumOffer.swift
//  Stashh
//

import Foundation

/// One price, as the App Store sells it to this person.
struct PremiumOffer: Equatable, Sendable {
    let price: Decimal
    /// ISO 4217.
    let currency: String
    /// The billed amount, written by the store.
    let displayPrice: String
    /// The same spread over months.
    let displayPricePerMonth: String
}
