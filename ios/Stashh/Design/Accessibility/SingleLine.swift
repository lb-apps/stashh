//
//  SingleLine.swift
//  Stashh
//

import SwiftUI

private struct SingleLine: ViewModifier {
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        content.lineLimit(typeSize.isAccessibilitySize ? nil : 1)
    }
}

extension View {
    /// One line, and as many as the words need at accessibility text sizes: large text that ends in
    /// an ellipsis helps nobody.
    func singleLine() -> some View {
        modifier(SingleLine())
    }
}
