//
//  StashhWidgets.swift
//  StashhWidgets
//

import SwiftUI
import WidgetKit

@main
struct StashhWidgets: WidgetBundle {
    var body: some Widget {
        RecentPlacesWidget()
        NearbyPlacesWidget()
    }
}
