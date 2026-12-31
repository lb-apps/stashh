//
//  Account.swift
//  Stashh
//

import Foundation

// MARK: - Me

/// GET /me
struct Me: Codable, Sendable, Hashable {
    let userId: String
    let displayName: String?
    let instagramUsername: String?
    /// The photo they gave their account.
    let photoUrl: String?
    let createdAt: Date
    let savedCount: Int
}

// MARK: - Billing

enum Plan: String, Codable, Sendable {
    case free, premium
}

enum BillingTask: String, Codable, Sendable {
    case firstList = "first_list"
    case firstWebVisit = "first_web_visit"
}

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
