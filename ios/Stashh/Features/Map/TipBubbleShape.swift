//
//  TipBubbleShape.swift
//  Stashh
//

import SwiftUI

/// A rounded card whose lower edge runs out into a tail.
struct TipBubbleShape: Shape {
    /// The middle of the tail, from the left edge.
    let tailX: CGFloat

    static let radius = Radius.button
    static let tail = CGSize(width: 16, height: 8)

    nonisolated func path(in rect: CGRect) -> Path {
        let tail = Self.tail
        let card = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height - tail.height)
        let tip = CGPoint(x: rect.minX + tailX, y: rect.maxY)
        var point = Path()
        point.move(to: CGPoint(x: tip.x - tail.width / 2, y: card.maxY))
        point.addQuadCurve(to: tip, control: CGPoint(x: tip.x - tail.width / 6, y: card.maxY))
        point.addQuadCurve(
            to: CGPoint(x: tip.x + tail.width / 2, y: card.maxY), control: CGPoint(x: tip.x + tail.width / 6, y: card.maxY)
        )
        point.closeSubpath()
        return Path(roundedRect: card, cornerRadius: Self.radius, style: .continuous).union(point)
    }
}
