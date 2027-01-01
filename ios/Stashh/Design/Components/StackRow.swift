//
//  StackRow.swift
//  Stashh
//

import SwiftUI

struct StackRow<Stack: View, Label: View>: View {
    let action: () -> Void
    @ViewBuilder let stack: Stack
    @ViewBuilder let text: Label

    @Environment(\.dynamicTypeSize) private var typeSize

    private static var stackWidth: CGFloat { 96 }

    var body: some View {
        Button(action: action) {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.lg))
                : AnyLayout(HStackLayout(spacing: Spacing.lg))
            layout {
                stack.frame(width: Self.stackWidth)
                VStack(alignment: .leading, spacing: Spacing.hairline) { text }
                    .singleLine()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
