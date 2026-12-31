//
//  View+Widget.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

extension View {
    /// What both widgets share: the white card, and text that grows but never past what fits.
    func widgetCard() -> some View {
        dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .containerBackground(AppColor.surfaceCard, for: .widget)
    }
}
