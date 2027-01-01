//
//  FilterChipStyle.swift
//  Stashh
//

import SwiftUI

extension View {
    /// The system's glass, in the colour of a selection once set. One style for both, so a menu stays
    /// open while its filter turns on.
    func filterChip(isOn: Bool) -> some View {
        buttonStyle(.glass(isOn ? .regular.tint(AppColor.selection) : .regular))
            .buttonBorderShape(.capsule)
            .foregroundStyle(isOn ? AppColor.accent : AppColor.textPrimary)
    }
}
