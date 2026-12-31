//
//  OpeningPeriod.swift
//  Stashh
//

import Foundation

/// One Google opening period. A `nil` `close` means open around the clock.
struct OpeningPeriod: Codable, Sendable, Hashable {
    let open: TimePoint
    let close: TimePoint?
}
