//
//  PurchaseOutcome.swift
//  Stashh
//

import Foundation

enum PurchaseOutcome: Equatable, Sendable {
    case purchased
    case cancelled
    /// Someone else has to approve it first (Ask to Buy).
    case pending
}
