//
//  TimePoint.swift
//  Stashh
//

import Foundation

/// A weekday and wall-clock time. `day` is 0 = Sunday … 6 = Saturday, as Google counts.
struct TimePoint: Codable, Sendable, Hashable {
    let day: Int
    let hour: Int
    let minute: Int
}
