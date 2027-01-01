//
//  EnterTransition.swift
//  Stashh
//

import SwiftUI

/// How something small comes and goes: it grows the last bit into place. With Reduce Motion it only fades.
struct EnterTransition: Transition {
    var anchor: UnitPoint = .center

    func body(content: Content, phase: TransitionPhase) -> some View {
        content.modifier(EnterEffect(isIn: phase.isIdentity, anchor: anchor))
    }
}

private struct EnterEffect: ViewModifier {
    let isIn: Bool
    let anchor: UnitPoint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(isIn || reduceMotion ? 1 : Motion.enterScale, anchor: anchor)
            .opacity(isIn ? 1 : 0)
    }
}

extension Transition where Self == EnterTransition {
    static var enter: EnterTransition { EnterTransition() }
    static func enter(from anchor: UnitPoint) -> EnterTransition { EnterTransition(anchor: anchor) }
}
