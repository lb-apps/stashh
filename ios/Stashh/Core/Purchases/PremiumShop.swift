//
//  PremiumShop.swift
//  Stashh
//

import Foundation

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
