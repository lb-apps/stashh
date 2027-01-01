//
//  MapButton.swift
//  Stashh
//

import SwiftUI

/// A round glass button over the map.
struct MapButton: View {
    let title: LocalizedStringResource
    let symbol: String
    var tint = AppColor.textPrimary
    var isBusy = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.pulse, isActive: isBusy)
                .foregroundStyle(tint)
                .frame(width: Spacing.xxl, height: Spacing.section)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .controlSize(.large)
        // Its symbol keeps its size over the map: at large text a touch and hold shows it large.
        .accessibilityShowsLargeContentViewer()
    }
}
