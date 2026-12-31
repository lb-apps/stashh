//
//  RecentPlacesWidget.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

/// The newest saves: one with its photo edge to edge, or three side by side.
struct RecentPlacesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RecentPlaces", provider: RecentPlacesProvider()) { entry in
            RecentPlacesView(content: entry.content).widgetCard()
        }
        .configurationDisplayName(Text(.homeSavedSpots))
        .description(Text(.widgetRecentDescription))
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}
