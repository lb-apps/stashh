//
//  WalkingRings.swift
//  Stashh
//

import Foundation

/// Which circles to draw around the person on the map: how many minutes' walk away a place is, read
/// off the map. Round minutes, and only as many circles as fit the zoom.
enum WalkingRings {

    /// How far from the start a minute's walk ends, in metres. People walk about 80 m a minute, but
    /// streets bend: the way there is about a quarter longer than the straight line.
    private static let metersPerMinute = 65.0

    /// Farther out than this, the circles are dots and nobody walks.
    private static let widestMap = 7_000.0
    /// How large a circle's radius may be, as a share of the map's width.
    private static let share = 0.1...0.62
    /// How far apart two circles must be, as a share too, for their labels not to touch.
    private static let gap = 0.08
    private static let most = 3
    private static let ladder = [1, 3, 5, 10, 15, 30, 45]

    /// Minutes, shortest first; none when the map shows too much.
    /// - Parameter width: What the map shows from side to side, in metres.
    static func minutes(width: Double) -> [Int] {
        guard width > 0, width <= widestMap else { return [] }
        let fitting = ladder.filter { share.contains(radius(minutes: $0) / width) }
        // From the outside in: the larger circle of two that are too close says more.
        let apart = fitting.reversed().reduce(into: [Int]()) { kept, minutes in
            if let outer = kept.last, radius(minutes: outer - minutes) / width < gap { return }
            kept.append(minutes)
        }
        return apart.prefix(most).reversed()
    }

    /// In metres.
    static func radius(minutes: Int) -> Double { Double(minutes) * metersPerMinute }
}
