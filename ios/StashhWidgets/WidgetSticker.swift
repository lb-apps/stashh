//
//  WidgetSticker.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

/// The category's sticker, where colours are drawn as they are.
struct WidgetSticker: View {
    let place: WidgetPlace
    var width: CGFloat = 24

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        // Without a photo the art behind it already carries the glyph.
        if renderingMode == .fullColor, place.photo != nil {
            CategorySticker(category: place.category, width: width)
        }
    }
}
