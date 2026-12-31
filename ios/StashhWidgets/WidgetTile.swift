//
//  WidgetTile.swift
//  StashhWidgets
//

import SwiftUI

/// One of several places in a widget: its photo and its caption.
struct WidgetTile: View {
    let place: WidgetPlace

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            WidgetPhoto(place: place)
                .clipShape(.rounded(Radius.button))
                .overlay(alignment: .bottomLeading) { WidgetSticker(place: place).padding(Spacing.xs) }
            WidgetCaption(place: place)
        }
        .accessibilityElement(children: .combine)
    }
}
