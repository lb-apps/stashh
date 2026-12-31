//
//  StackRow.swift
//  Stashh
//

import SwiftUI

struct StackRow<Stack: View, Label: View>: View {
    let action: () -> Void
    @ViewBuilder let stack: Stack
    @ViewBuilder let text: Label

    private static var stackWidth: CGFloat { 92 }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.lg) {
                stack.frame(width: Self.stackWidth)
                VStack(alignment: .leading, spacing: Spacing.hairline) { text }
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
