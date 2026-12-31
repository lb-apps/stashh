//
//  AccountStore.swift
//  Stashh
//

import Foundation
import Observation

/// Who is signed in, and their plan. Read from the backend, never worked out here.
@MainActor
@Observable
final class AccountStore {
    private(set) var me: Me?
    private(set) var billing: BillingStatus?
    /// A new photo is on its way to the backend, or the old one is being removed.
    private(set) var isChangingPhoto = false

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
        if let me = loaded.0 { show(me) }
        if let billing = loaded.1 { show(billing) }
    }

    /// After a purchase: the backend re-reads the subscription and writes the plan.
    func sync() async {
        let session = session
        guard let billing = try? await repository.syncBilling(), session == self.session else { return }
        show(billing)
    }

    // MARK: - Photo

    func setPhoto(jpeg: Data) async throws(APIError) {
        try await changePhoto { [repository] () async throws(APIError) in try await repository.setPhoto(jpeg: jpeg) }
    }

    func removePhoto() async throws(APIError) {
        try await changePhoto { [repository] () async throws(APIError) in try await repository.removePhoto() }
    }

    private func changePhoto(_ change: () async throws(APIError) -> Me) async throws(APIError) {
        guard !isChangingPhoto else { return }
        let session = session
        isChangingPhoto = true
        defer { if session == self.session { isChangingPhoto = false } }
        let me = try await change()
        // Loaded before it is shown, so the new photo takes the old one's place without a gap.
        if let url = me.photo { _ = try? await ImagePipeline.shared.image(for: url, maxPixels: AccountPhoto.pixels) }
        guard session == self.session else { return }
        show(me)
    }

    // MARK: - Showing

    private func show(_ me: Me) {
        guard me != self.me else { return }
        self.me = me
        analytics.setProfile(
            AnalyticsProfile(name: me.displayName, instagramUsername: me.instagramUsername, createdAt: me.createdAt)
        )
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
        isChangingPhoto = false
    }
}
