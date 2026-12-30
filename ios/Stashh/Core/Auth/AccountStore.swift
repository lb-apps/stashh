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

    init(repository: any AccountRepositoryProtocol) {
        self.repository = repository
    }

    /// Keeps what it had when the backend cannot be reached.
    func refresh() async {
        async let me = try? repository.me()
        async let billing = try? repository.billing()
        let loaded = await (me, billing)
        if let me = loaded.0 { self.me = me }
        if let billing = loaded.1 { self.billing = billing }
    }

    func clear() {
        me = nil
        billing = nil
    }
}
