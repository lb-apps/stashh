//
//  MetaDot.swift
//  Stashh
//

import SwiftUI

struct MetaDot: View {
    var body: some View {
        Circle()
            .fill(AppColor.textTertiary)
            .frame(width: 3, height: 3)
            .accessibilityHidden(true)
    }
}
