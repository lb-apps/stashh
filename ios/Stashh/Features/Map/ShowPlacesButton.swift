//
//  ShowPlacesButton.swift
//  Stashh
//

import SwiftUI

/// Closes the filter; says so when nothing on the map matches it.
struct ShowPlacesButton: View {
    let hasMatches: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(hasMatches ? .filterShow : .filterNothingMatches)
                .textStyle(.label)
                .contentTransition(.opacity)
        }
        .buttonStyle(.glassProminent)
        .buttonSizing(.flexible)
        .controlSize(.extraLarge)
        .padding(.horizontal, Spacing.gutter)
        // A phone with a home button has no safe area below it.
        .padding(.bottom, Spacing.lg)
        .animation(Motion.pop, value: hasMatches)
    }
}
