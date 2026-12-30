//
//  PressableStyle.swift
//  Stashh
//

import SwiftUI

/// Press feedback for content that is itself the button: tiles, cards, rows. Real controls keep
/// the system's button styles.
struct PressableStyle: ButtonStyle {
    var scale = Motion.pressScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed && !reduceMotion ? scale : 1)
            .opacity(configuration.isPressed && reduceMotion ? 0.7 : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableStyle {
    static var pressable: PressableStyle { PressableStyle() }
    static var pressableTight: PressableStyle { PressableStyle(scale: Motion.pressScaleTight) }
}
