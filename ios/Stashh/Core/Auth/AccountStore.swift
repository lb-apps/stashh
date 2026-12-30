//
//  AccountStore.swift
//  Stashh
//

import Observation

/// Who is signed in, and their plan. Read from the backend, never worked out here.
@MainActor
@Observable
final class AccountStore {
    private(set) var me: Me?
    private(set) var billing: BillingStatus?

    private let repository: any AccountRepositoryProtocol
    private let analytics: any Analytics
    /// Which person this is; an answer for the one before is dropped.
    private var session = 0

    init(repository: any AccountRepositoryProtocol, analytics: any Analytics) {
        self.repository = repository
        self.analytics = analytics
    }

    /// Keeps what it had when the backend cannot be reached.
    func refresh() async {
        let session = session
        async let me = try? repository.me()
        async let billing = try? repository.billing()
        let loaded = await (me, billing)
        guard session == self.session else { return }
        if let me = loaded.0, me != self.me {
            self.me = me
            analytics.setProfile(
                AnalyticsProfile(name: me.displayName, instagramUsername: me.instagramUsername, createdAt: me.createdAt)
            )
        }
        if let billing = loaded.1 { show(billing) }
    }

    /// After a purchase: the backend re-reads the subscription and writes the plan.
    func sync() async {
        let session = session
        guard let billing = try? await repository.syncBilling(), session == self.session else { return }
        show(billing)
    }

    private func show(_ billing: BillingStatus) {
        guard billing != self.billing else { return }
        if billing.plan != self.billing?.plan { analytics.setProfile(AnalyticsProfile(plan: billing.plan)) }
        self.billing = billing
    }

    func clear() {
        session += 1
        me = nil
        billing = nil
    }
}
