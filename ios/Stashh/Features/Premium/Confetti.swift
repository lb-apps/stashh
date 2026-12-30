//
//  Confetti.swift
//  Stashh
//

import SwiftUI

/// One burst of paper from its middle, once. Nothing for people who ask for reduced motion.
struct Confetti: View {
    private struct Piece {
        let velocity: CGVector
        let spin: Double
        let size: CGSize
        let color: Color
    }

    private static let duration = 2.6
    /// Points per second squared.
    private static let gravity = 620.0
    /// How much of its speed a piece keeps each second: paper slows down fast.
    private static let drag = 0.22
    private static let canvas: CGFloat = 900

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now
    @State private var isOver = false
    @State private var pieces = Self.burst()

    var body: some View {
        if !reduceMotion, !isOver {
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    draw(at: timeline.date.timeIntervalSince(start), in: context, size: size)
                }
            }
            .frame(width: Self.canvas, height: Self.canvas)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task {
                try? await Task.sleep(for: .seconds(Self.duration))
                isOver = true
            }
        }
    }

    private func draw(at time: Double, in context: GraphicsContext, size: CGSize) {
        // With drag the distance flown levels off; what is left is the fall.
        let flown = (1 - pow(Self.drag, time)) / -log(Self.drag)
        let fade = 1 - max(0, (time - Self.duration * 0.6) / (Self.duration * 0.4))
        for piece in pieces {
            var context = context
            context.opacity = max(0, fade)
            context.translateBy(
                x: size.width / 2 + piece.velocity.dx * flown,
                y: size.height / 2 + piece.velocity.dy * flown + Self.gravity * (time - flown) * 0.45
            )
            context.rotate(by: .radians(piece.spin * time))
            // Edge on and flat again, as paper tumbles.
            context.scaleBy(x: 1, y: cos(piece.spin * time * 1.3))
            let frame = CGRect(x: -piece.size.width / 2, y: -piece.size.height / 2, width: piece.size.width, height: piece.size.height)
            context.fill(Path(roundedRect: frame, cornerRadius: 2), with: .color(piece.color))
        }
    }

    private static func burst() -> [Piece] {
        let colors = [AppColor.cobalt500, AppColor.acid, AppColor.magenta, AppColor.yellow]
        return (0 ..< 80).map { number in
            // Mostly up and out to the sides.
            let angle = Double.random(in: -.pi * 0.95 ... -.pi * 0.05)
            let speed = Double.random(in: 260 ... 760)
            return Piece(
                velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed),
                spin: .random(in: -9 ... 9),
                size: CGSize(width: .random(in: 7 ... 11), height: .random(in: 10 ... 16)),
                color: colors[number % colors.count]
            )
        }
    }
}
