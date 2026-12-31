//
//  PhaseMark.swift
//  StashhShare
//

import SwiftUI

/// The moment's mark: a paper plane that becomes a tick, or what is in the way.
struct PhaseMark: View {
    private static let size: CGFloat = 132

    let phase: ShareModel.Phase

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: Self.size * 0.42, weight: .bold))
            .foregroundStyle(AppColor.accent)
            .contentTransition(.symbolEffect(.replace))
            .frame(width: Self.size, height: Self.size)
            .background { Circle().fill(AppColor.white.glossy()).elevation(.cardLarge) }
            .accessibilityHidden(true)
    }

    private var symbol: String {
        switch phase {
        case .sending: "paperplane.fill"
        case .sent: "checkmark"
        case .failed(.quota): "hourglass"
        case .failed(.signedOut): "person.fill"
        case .failed(.offline): "wifi.slash"
        case .failed: "exclamationmark"
        }
    }
}
