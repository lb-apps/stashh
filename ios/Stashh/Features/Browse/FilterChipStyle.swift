//
//  FilterChipStyle.swift
//  Stashh
//

import SwiftUI

extension View {
    /// The system's glass, cobalt once set. One style for both, so a menu stays open while its
    /// filter turns on.
    func filterChip(isOn: Bool) -> some View {
        buttonStyle(.glass(isOn ? .regular.tint(AppColor.accent) : .regular))
            .buttonBorderShape(.capsule)
            .foregroundStyle(isOn ? AppColor.textOnAccent : AppColor.textPrimary)
    }
}
