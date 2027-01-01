//
//  NearbyPlacesWidget.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

/// The saved places within a walk, nearest first: three on the home screen, the nearest on the lock screen.
struct NearbyPlacesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NearbyPlaces", provider: NearbyPlacesProvider()) { entry in
            NearbyPlacesView(content: entry.content).widgetCard()
        }
        .configurationDisplayName(Text(.homeNearYou))
        .description(Text(.widgetNearbyDescription))
        .supportedFamilies([.systemMedium, .accessoryRectangular])
        .contentMarginsDisabled()
    }
}
