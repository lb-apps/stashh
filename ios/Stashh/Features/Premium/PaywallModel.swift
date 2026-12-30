//
//  PaywallModel.swift
//  Stashh
//

import Foundation
import Observation

/// One visit to the paywall: the prices, the chosen one, and the purchase.
@MainActor
@Observable
final class PaywallModel {
    enum Activity: Equatable {
        case loading
        case idle
        case buying
        case restoring
        /// Premium is on.
        case done
    }

    /// What there is to say above the button.
    enum Notice: Equatable {
        case failed
        case offersUnavailable
        case awaitingApproval
        case nothingToRestore
        /// Paid, and the backend does not show it yet.
        case settling
    }

    private(set) var offers: PremiumOffers?
    private(set) var period: PremiumPeriod = .yearly
    private(set) var activity: Activity = .loading
    private(set) var notice: Notice?

    private let shop: any PremiumShop
    private let account: AccountStore
    private let analytics: any Analytics
    /// Waits between asks for the plan after a purchase.
    private let syncDelays: [Duration]

    init(
        shop: any PremiumShop,
        account: AccountStore,
        analytics: any Analytics,
        syncDelays: [Duration] = [.zero, .seconds(1), .seconds(3)]
    ) {
        self.shop = shop
        self.account = account
        self.analytics = analytics
        self.syncDelays = syncDelays
    }

    // MARK: - Offers

    func load() async {
        activity = .loading
        notice = nil
        do {
            offers = try await shop.offers()
        } catch is CancellationError {
            return
        } catch {
            notice = .offersUnavailable
        }
        activity = .idle
    }

    func choose(_ period: PremiumPeriod) {
        guard period != self.period, activity == .idle else { return }
        self.period = period
        analytics.track(.premiumPeriodChanged(period))
    }

    // MARK: - Buying

    func buy() async {
        guard activity == .idle, let offer = offers?[period] else { return }
        let period = period
        analytics.track(.premiumPlanSelected(period))
        activity = .buying
        notice = nil
        do {
            switch try await shop.buy(period) {
            case .purchased:
                analytics.track(.premiumPurchased(period, price: offer.price, currency: offer.currency))
                await settle()
            case .cancelled:
                analytics.track(.premiumCheckoutClosed(period))
                activity = .idle
            case .pending:
                notice = .awaitingApproval
                activity = .idle
            }
        } catch {
            analytics.track(.premiumCheckoutFailed(period))
            notice = .failed
            activity = .idle
        }
    }

    func restore() async {
        guard activity == .idle else { return }
        activity = .restoring
        notice = nil
        do {
            if try await shop.restore() {
                await settle()
            } else {
                notice = .nothingToRestore
                activity = .idle
            }
        } catch {
            notice = .failed
            activity = .idle
        }
    }

    /// The money is taken; the plan shows once the backend has read it from RevenueCat. Its webhook
    /// gets there too, so a plan that is late still comes.
    private func settle() async {
        for delay in syncDelays {
            try? await Task.sleep(for: delay)
            await account.sync()
            if account.billing?.plan == .premium {
                activity = .done
                return
            }
        }
        notice = .settling
        activity = .idle
    }
}
