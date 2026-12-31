//
//  PremiumOffers.swift
//  Stashh
//

import Foundation

struct PremiumOffers: Equatable, Sendable {
    let monthly: PremiumOffer
    let yearly: PremiumOffer

    subscript(period: PremiumPeriod) -> PremiumOffer {
        switch period {
        case .monthly: monthly
        case .yearly: yearly
        }
    }

    /// What yearly saves against twelve monthly payments, as a fraction; `nil` when it saves nothing.
    var yearlySaving: Double? {
        let twelve = NSDecimalNumber(decimal: monthly.price * 12).doubleValue
        guard twelve > 0 else { return nil }
        let saving = 1 - NSDecimalNumber(decimal: yearly.price).doubleValue / twelve
        return saving >= 0.01 ? saving : nil
    }
}
