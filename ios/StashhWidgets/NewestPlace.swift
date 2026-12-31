//
//  NewestPlace.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

struct NewestPlace: View {
    let place: WidgetPlace

    var body: some View {
        VStack(spacing: 0) {
            WidgetPhoto(place: place)
                .overlay(alignment: .bottomLeading) {
                    WidgetSticker(place: place, width: 32).offset(forward: Spacing.lg, y: Spacing.sm)
                }
                .zIndex(1)
            WidgetCaption(place: place)
                .padding(.horizontal, Spacing.xl)
                .padding(.top, Spacing.lg)
                .padding(.bottom, Spacing.lg)
        }
        .accessibilityElement(children: .combine)
    }
}
