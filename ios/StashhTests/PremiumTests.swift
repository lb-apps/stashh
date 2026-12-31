//
//  PremiumTests.swift
//  StashhTests
//

import Foundation
import Testing
@testable import Stashh

@MainActor
private final class Shop: PremiumShop {
    var outcome: Result<PurchaseOutcome, any Error> = .success(.purchased)
    var restores = false
    var canLoad = true
    private(set) var bought: [PremiumPeriod] = []

    func open(for userId: String) {}
    func offers() async throws -> PremiumOffers {
        guard canLoad else { throw URLError(.notConnectedToInternet) }
        return .fixture()
    }
    func buy(_ period: PremiumPeriod) async throws -> PurchaseOutcome {
        bought.append(period)
        return try outcome.get()
    }
    func restore() async throws -> Bool { restores }
    func managementURL() async -> URL? { nil }
}

/// A backend whose plan turns Premium after so many syncs.
private actor Account: AccountRepositoryProtocol {
    private var syncsLeft: Int
    init(premiumAfter syncs: Int) { syncsLeft = syncs }

    func me() async throws(APIError) -> Me { throw .unauthorized }
    func setPhoto(jpeg: Data) async throws(APIError) -> Me { throw .unauthorized }
    func removePhoto() async throws(APIError) -> Me { throw .unauthorized }
    func billing() async throws(APIError) -> BillingStatus { .fixture(plan: .free) }
    func syncBilling() async throws(APIError) -> BillingStatus {
        syncsLeft -= 1
        return .fixture(plan: syncsLeft <= 0 ? .premium : .free)
    }
}

private extension PremiumOffers {
    static func fixture(monthly: Decimal = 129.99, yearly: Decimal = 999.99) -> PremiumOffers {
        func offer(_ price: Decimal) -> PremiumOffer {
            PremiumOffer(price: price, currency: "TRY", displayPrice: "₺\(price)", displayPricePerMonth: "")
        }
        return PremiumOffers(monthly: offer(monthly), yearly: offer(yearly))
    }
}

private extension BillingStatus {
    static func fixture(plan: Plan) -> BillingStatus {
        BillingStatus(
            plan: plan, planSource: nil, planExpiresAt: nil, store: nil, dailyLimit: 5, usedToday: 0,
            planLimits: PlanLimits(free: 5, premium: 50), nextFreeAt: nil, credits: 0, tasks: []
        )
    }
}

@Suite("Premium offers")
struct PremiumOffersTests {
    @Test("Yearly is measured against twelve months")
    func saving() throws {
        let saving = try #require(PremiumOffers.fixture().yearlySaving)
        #expect(abs(saving - 0.359) < 0.001)
    }

    @Test("No saving is claimed where there is none")
    func noSaving() {
        #expect(PremiumOffers.fixture(monthly: 10, yearly: 120).yearlySaving == nil)
        #expect(PremiumOffers.fixture(monthly: 0, yearly: 0).yearlySaving == nil)
    }
}

@MainActor
@Suite("Paywall")
struct PaywallModelTests {
    private let analytics = RecordingAnalytics()
    private let shop = Shop()

    private func model(premiumAfter syncs: Int = 1) async -> PaywallModel {
        let account = AccountStore(repository: Account(premiumAfter: syncs), analytics: NoAnalytics())
        let model = PaywallModel(shop: shop, account: account, analytics: analytics, syncDelays: [.zero, .zero])
        await model.load()
        return model
    }

    @Test("Buys the chosen period and waits for the plan")
    func buys() async {
        let model = await model(premiumAfter: 2)
        model.choose(.monthly)
        await model.buy()
        #expect(shop.bought == [.monthly])
        #expect(model.activity == .done)
        #expect(analytics.calls == [
            .track(.premiumPeriodChanged(.monthly)), .track(.premiumPlanSelected(.monthly)),
            .track(.premiumPurchased(.monthly, price: 129.99, currency: "TRY")),
        ])
    }

    @Test("A paid plan the backend does not show yet is not a failure")
    func settles() async {
        let model = await model(premiumAfter: 9)
        await model.buy()
        #expect(model.activity == .idle)
        #expect(model.notice == .settling)
    }

    @Test("Closing the store's sheet says nothing")
    func cancels() async {
        shop.outcome = .success(.cancelled)
        let model = await model()
        await model.buy()
        #expect(model.activity == .idle)
        #expect(model.notice == nil)
        #expect(analytics.calls.last == .track(.premiumCheckoutClosed(.yearly)))
    }

    @Test("Ask to Buy waits, a failed purchase can be tried again")
    func pendingAndFailed() async {
        let model = await model()
        shop.outcome = .success(.pending)
        await model.buy()
        #expect(model.notice == .awaitingApproval)
        shop.outcome = .failure(URLError(.timedOut))
        await model.buy()
        #expect(model.notice == .failed)
        #expect(analytics.calls.last == .track(.premiumCheckoutFailed(.yearly)))
        shop.outcome = .success(.purchased)
        await model.buy()
        #expect(model.activity == .done)
    }

    @Test("Without prices nothing can be bought until they load")
    func noOffers() async {
        shop.canLoad = false
        let model = await model()
        #expect(model.notice == .offersUnavailable)
        await model.buy()
        #expect(shop.bought.isEmpty)
        shop.canLoad = true
        await model.load()
        #expect(model.offers != nil)
        #expect(model.notice == nil)
    }

    @Test("Restoring brings Premium back, or says there is none")
    func restores() async {
        let model = await model()
        await model.restore()
        #expect(model.notice == .nothingToRestore)
        shop.restores = true
        await model.restore()
        #expect(model.activity == .done)
        #expect(analytics.calls.isEmpty)
    }
}
