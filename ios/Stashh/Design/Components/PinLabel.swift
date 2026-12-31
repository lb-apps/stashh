//
//  PinLabel.swift
//  Stashh
//

import SwiftUI

struct PinLabel: View {
    let name: String

    var body: some View {
        Text(name)
            .textStyle(.nano)
            .foregroundStyle(AppColor.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xxs)
            .background { Capsule().fill(AppColor.white).elevation(.float) }
            .fixedSize()
    }
}
