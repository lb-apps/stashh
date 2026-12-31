//
//  MapLabels.swift
//  Stashh
//

import SwiftUI

/// Which places on the map have room for their name, and on which side. MapKit makes room for whole
/// annotations only: a name that counted as part of its pin would merge pins that do not touch.
enum MapLabels {

    struct Pin {
        let id: String
        let disc: CGRect
        /// The size of its name; `nil` for a pin that has none beside it.
        let name: CGSize?
    }

    /// - Parameters:
    ///   - screen: A name stays inside it from side to side.
    ///   - shown: The names on screen now. They go first and keep their side, so a name does not come
    ///     and go while its neighbours move.
    static func fitting(
        _ pins: [Pin],
        gap: CGFloat = 0,
        around obstacles: [CGRect],
        in screen: CGRect,
        isMirrored: Bool = false,
        shown: [String: HorizontalEdge]
    ) -> [String: HorizontalEdge] {
        var written: [CGRect] = []
        var sides: [String: HorizontalEdge] = [:]
        for pin in pins.filter({ shown[$0.id] != nil }) + pins.filter({ shown[$0.id] == nil }) {
            guard let name = pin.name else { continue }
            let first = shown[pin.id] ?? .trailing
            for side in [first, first == .trailing ? .leading : .trailing] {
                let isRight = (side == .trailing) != isMirrored
                let frame = CGRect(
                    x: isRight ? pin.disc.maxX + gap : pin.disc.minX - gap - name.width,
                    y: pin.disc.midY - name.height / 2,
                    width: name.width,
                    height: name.height
                )
                guard
                    frame.minX >= screen.minX, frame.maxX <= screen.maxX,
                    !written.contains(where: frame.intersects),
                    !obstacles.contains(where: frame.intersects),
                    !pins.contains(where: { $0.id != pin.id && $0.disc.intersects(frame) })
                else { continue }
                written.append(frame)
                sides[pin.id] = side
                break
            }
        }
        return sides
    }
}
