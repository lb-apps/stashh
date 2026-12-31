//
//  PlaceActions.swift
//  Stashh
//

import SwiftUI

/// The two things to do with a place, side by side, or stacked where the words need the width.
struct PlaceActions: View {
    let place: Place
    let onSave: () -> Void

    var body: some View {
        GlassEffectContainer(spacing: Spacing.md) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.md) {
                    DirectionsButton(place: place)
                    SaveToListButton(isSaved: !place.listIds.isEmpty, action: onSave)
                }
                VStack(spacing: Spacing.md) {
                    DirectionsButton(place: place)
                    SaveToListButton(isSaved: !place.listIds.isEmpty, action: onSave)
                }
            }
        }
        .buttonSizing(.flexible)
        .controlSize(.extraLarge)
        .padding(.horizontal, Spacing.gutter)
    }
}
