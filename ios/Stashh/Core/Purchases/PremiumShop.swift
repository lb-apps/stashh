//
//  PremiumShop.swift
//  Stashh
//

import Foundation

// MARK: - What is sold

/// Premium's two prices, the one most people keep first.
enum PremiumPeriod: String, Sendable, CaseIterable, Identifiable {
    case yearly, monthly

    var id: Self { self }
}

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

// MARK: - PremiumShop

/// Where Premium is bought. It only takes the money: the plan is the backend's to write, from what
/// RevenueCat tells it (`AccountStore.sync`).
@MainActor
protocol PremiumShop: AnyObject {
    /// Purchases belong to this person from now on.
    func open(for userId: String)
    func offers() async throws -> PremiumOffers
    func buy(_ period: PremiumPeriod) async throws -> PurchaseOutcome
    /// Looks for a subscription this Apple Account already has. Returns whether it gives Premium.
    func restore() async throws -> Bool
    /// Where a subscription bought elsewhere (the web) is changed or cancelled.
    func managementURL() async -> URL?
}

enum PurchaseOutcome: Equatable, Sendable {
    case purchased
    case cancelled
    /// Someone else has to approve it first (Ask to Buy).
    case pending
}
