//
//  WidgetPhoto.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

/// A place's photo, or its category's art. On a tinted or clear home screen photos keep their
/// colours and the art becomes a pale tile, since the system flattens every colour to one.
struct WidgetPhoto: View {
    let place: WidgetPlace

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        Color.clear
            .overlay {
                if let photo = place.photo {
                    Image(uiImage: photo)
                        .resizable()
                        .widgetAccentedRenderingMode(.fullColor)
                        .scaledToFill()
                } else if renderingMode == .fullColor {
                    Rectangle().fill(AppGradient.category(place.category))
                    CategoryGlyph(category: place.category, size: 34).opacity(0.7)
                } else {
                    Rectangle().fill(AppColor.white.opacity(0.18))
                    CategoryGlyph(category: place.category, size: 34)
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}
