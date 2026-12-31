//
//  BillingStatus.swift
//  Stashh
//

import Foundation

/// GET /billing: the plan, today's allowance and credits. Only the backend changes any of it.
struct BillingStatus: Codable, Sendable, Hashable {
    let plan: Plan
    let planSource: String?
    let planExpiresAt: Date?
    let store: String?
    let dailyLimit: Int
    let usedToday: Int
    let planLimits: PlanLimits
    let nextFreeAt: Date?
    let credits: Int
    let tasks: [TaskStatus]

    /// Bought, not given by Stashh.
    var isSubscription: Bool { planSource == "revenuecat" }
    var isFromAppStore: Bool { store == "APP_STORE" }
    var leftToday: Int { max(0, dailyLimit - usedToday) }

    struct PlanLimits: Codable, Sendable, Hashable {
        let free: Int
        let premium: Int
    }

    struct TaskStatus: Codable, Sendable, Hashable {
        /// `nil` for a task this version does not know.
        let task: BillingTask?
        let credits: Int
        let done: Bool

        private enum CodingKeys: String, CodingKey { case task, credits, done }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            task = BillingTask(rawValue: try container.decode(String.self, forKey: .task))
            credits = try container.decode(Int.self, forKey: .credits)
            done = try container.decode(Bool.self, forKey: .done)
        }
    }
}
