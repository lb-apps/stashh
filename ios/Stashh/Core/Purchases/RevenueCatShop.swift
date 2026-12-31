//
//  RevenueCatShop.swift
//  Stashh
//

import Foundation
import RevenueCat

/// The App Store through RevenueCat, the same project the web sells through. The customer is always
/// the signed-in Supabase user, never an anonymous one, so a purchase lands on the same person in
/// RevenueCat, Supabase and Mixpanel.
@MainActor
final class RevenueCatShop: PremiumShop {
    private enum Failure: Error {
        case nobodySignedIn
        /// The `default` offering lacks a monthly or a yearly package.
        case notForSale
    }

    private static let entitlement = "premium"

    private let apiKey: String
    private var userId: String?
    /// What `offers` last returned, for `buy`.
    private var packages: [PremiumPeriod: Package] = [:]

    init(apiKey: String) {
        self.apiKey = apiKey
    }

    func open(for userId: String) {
        self.userId = userId
        packages = [:]
        // Now, not at the first sale: a purchase approved while the app was closed is waiting.
        Task { _ = try? await purchases() }
    }

    func offers() async throws -> PremiumOffers {
        guard let offering = try await purchases().offerings().current,
              let monthly = offering.monthly, let yearly = offering.annual
        else { throw Failure.notForSale }
        packages = [.monthly: monthly, .yearly: yearly]
        return PremiumOffers(monthly: Self.offer(monthly), yearly: Self.offer(yearly))
    }

    func buy(_ period: PremiumPeriod) async throws -> PurchaseOutcome {
        let shop = try await purchases()
        guard let package = packages[period] else { throw Failure.notForSale }
        do {
            return try await shop.purchase(package: package).userCancelled ? .cancelled : .purchased
        } catch ErrorCode.purchaseCancelledError {
            return .cancelled
        } catch ErrorCode.paymentPendingError {
            return .pending
        }
    }

    func restore() async throws -> Bool {
        try await purchases().restorePurchases().entitlements[Self.entitlement]?.isActive == true
    }

    func managementURL() async -> URL? {
        try? await purchases().customerInfo().managementURL
    }

    // MARK: - RevenueCat

    /// The SDK, on the person who is signed in now.
    private func purchases() async throws -> Purchases {
        guard let userId else { throw Failure.nobodySignedIn }
        guard Purchases.isConfigured else {
            Purchases.logLevel = .error
            return Purchases.configure(with: Configuration.builder(withAPIKey: apiKey).with(appUserID: userId).build())
        }
        if Purchases.shared.appUserID != userId { _ = try await Purchases.shared.logIn(userId) }
        return Purchases.shared
    }

    private static func offer(_ package: Package) -> PremiumOffer {
        let product = package.storeProduct
        return PremiumOffer(
            price: product.price,
            currency: product.currencyCode ?? "",
            displayPrice: product.localizedPriceString,
            displayPricePerMonth: product.localizedPricePerMonth ?? product.localizedPriceString
        )
    }
}
